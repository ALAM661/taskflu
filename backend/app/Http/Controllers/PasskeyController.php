<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Api\AuthController as MobileAuthController;
use App\Models\PasskeyCeremony;
use App\Models\PasskeyCredential;
use App\Models\User;
use App\Services\PasskeyService;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Throwable;
use Webauthn\AuthenticatorAssertionResponse;
use Webauthn\AuthenticatorAssertionResponseValidator;
use Webauthn\AuthenticatorAttestationResponse;
use Webauthn\AuthenticatorAttestationResponseValidator;
use Webauthn\AuthenticatorSelectionCriteria;
use Webauthn\CredentialRecord;
use Webauthn\PublicKeyCredential;
use Webauthn\PublicKeyCredentialCreationOptions;
use Webauthn\PublicKeyCredentialParameters;
use Webauthn\PublicKeyCredentialRequestOptions;
use Webauthn\PublicKeyCredentialRpEntity;
use Webauthn\PublicKeyCredentialUserEntity;
use Cose\Algorithms;
use ParagonIE\ConstantTime\Base64UrlSafe;

class PasskeyController extends Controller
{
    private const CEREMONY_LIFETIME_SECONDS = 120;

    public function index(Request $request): JsonResponse
    {
        return response()->json([
            'passkeys' => $request->user()->passkeyCredentials()
                ->orderByDesc('created_at')
                ->get(['id', 'name', 'created_at', 'last_used_at'])
                ->map(fn (PasskeyCredential $passkey): array => [
                    'id' => $passkey->id,
                    'name' => $passkey->name,
                    'created_at' => $passkey->created_at?->toIso8601String(),
                    'last_used_at' => $passkey->last_used_at?->toIso8601String(),
                ])
                ->values(),
        ]);
    }

    public function registrationOptions(Request $request, PasskeyService $passkeys): JsonResponse
    {
        $validated = $request->validate(['password' => ['required', 'string', 'max:255']]);
        /** @var User $user */
        $user = $request->user();
        if (! Hash::check($validated['password'], $user->password)) {
            return response()->json(['message' => __('Mot de passe incorrect.')], 422);
        }

        try {
            $excluded = $user->passkeyCredentials()->get()->map(
                fn (PasskeyCredential $passkey) => $this->credentialRecord($passkey, $passkeys)
                    ->getPublicKeyCredentialDescriptor()
            )->all();

            $selection = AuthenticatorSelectionCriteria::create(
                userVerification: AuthenticatorSelectionCriteria::USER_VERIFICATION_REQUIREMENT_REQUIRED,
                residentKey: AuthenticatorSelectionCriteria::RESIDENT_KEY_REQUIREMENT_REQUIRED,
            );
            $options = PublicKeyCredentialCreationOptions::create(
                rp: PublicKeyCredentialRpEntity::create('Carrez Connect', $passkeys->relyingPartyId()),
                user: PublicKeyCredentialUserEntity::create(
                    $user->email,
                    $passkeys->userHandle($user),
                    $user->name,
                ),
                challenge: random_bytes(32),
                pubKeyCredParams: [
                    PublicKeyCredentialParameters::createPk(Algorithms::COSE_ALGORITHM_ES256),
                    PublicKeyCredentialParameters::createPk(Algorithms::COSE_ALGORITHM_RS256),
                ],
                authenticatorSelection: $selection,
                attestation: PublicKeyCredentialCreationOptions::ATTESTATION_CONVEYANCE_PREFERENCE_NONE,
                excludeCredentials: $excluded,
                timeout: 60_000,
            );

            return $this->startCeremony(
                'registration',
                $user,
                $passkeys->serializer()->serialize($options, 'json'),
                $passkeys,
            );
        } catch (Throwable $exception) {
            report($exception);

            return response()->json(['message' => __('Impossible de préparer cette passkey.')], 503);
        }
    }

    public function register(Request $request, PasskeyService $passkeys): JsonResponse
    {
        $validated = $this->validateCredentialResponse($request, includeName: true);
        $ceremony = $this->consumeCeremony(
            $validated['ceremony_id'],
            'registration',
            (int) $request->user()->getKey(),
        );

        try {
            $serializer = $passkeys->serializer();
            $options = $serializer->deserialize(
                Crypt::decryptString($ceremony->options_json),
                PublicKeyCredentialCreationOptions::class,
                'json',
            );
            $credential = $this->loadCredential($validated['credential'], $passkeys);
            if (! $credential->response instanceof AuthenticatorAttestationResponse) {
                throw new \UnexpectedValueException('Expected an attestation response.');
            }
            $this->assertCredentialIdMatches($validated['credential'], $credential->rawId);

            $record = AuthenticatorAttestationResponseValidator::create(
                $passkeys->ceremonyFactory()->creationCeremony()
            )->check(
                $credential->response,
                $options,
                $passkeys->relyingPartyId(),
            );

            if (! hash_equals($passkeys->userHandle($request->user()), $record->userHandle)) {
                throw new \UnexpectedValueException('The credential user handle does not match the account.');
            }

            $request->user()->passkeyCredentials()->create([
                'credential_hash' => hash('sha256', $record->publicKeyCredentialId),
                'credential_data' => Crypt::encryptString($serializer->serialize($record, 'json')),
                'name' => trim($validated['name'] ?? '') ?: 'Passkey',
            ]);

            return response()->json([
                'created' => true,
                'message' => __('Passkey ajoutée à ce compte.'),
            ], 201);
        } catch (Throwable $exception) {
            Log::notice('Passkey registration rejected', ['exception' => $exception::class]);

            return response()->json([
                'message' => __('La passkey n’a pas pu être vérifiée. Recommencez la procédure.'),
            ], 422);
        }
    }

    public function destroy(Request $request, int $passkey): JsonResponse
    {
        $request->user()->passkeyCredentials()->findOrFail($passkey)->delete();

        return response()->json(['deleted' => true]);
    }

    public function authenticationOptions(PasskeyService $passkeys): JsonResponse
    {
        try {
            $options = PublicKeyCredentialRequestOptions::create(
                challenge: random_bytes(32),
                rpId: $passkeys->relyingPartyId(),
                allowCredentials: [],
                userVerification: PublicKeyCredentialRequestOptions::USER_VERIFICATION_REQUIREMENT_REQUIRED,
                timeout: 60_000,
            );

            return $this->startCeremony(
                'authentication',
                null,
                $passkeys->serializer()->serialize($options, 'json'),
                $passkeys,
            );
        } catch (Throwable $exception) {
            report($exception);

            return response()->json(['message' => __('Les passkeys sont momentanément indisponibles.')], 503);
        }
    }

    public function authenticate(
        Request $request,
        PasskeyService $passkeys,
        MobileAuthController $auth,
    ): JsonResponse {
        $validated = $this->validateCredentialResponse($request);
        $ceremony = $this->consumeCeremony($validated['ceremony_id'], 'authentication', null);

        try {
            $serializer = $passkeys->serializer();
            $options = $serializer->deserialize(
                Crypt::decryptString($ceremony->options_json),
                PublicKeyCredentialRequestOptions::class,
                'json',
            );
            $credential = $this->loadCredential($validated['credential'], $passkeys);
            if (! $credential->response instanceof AuthenticatorAssertionResponse) {
                throw new \UnexpectedValueException('Expected an assertion response.');
            }
            $this->assertCredentialIdMatches($validated['credential'], $credential->rawId);

            $stored = PasskeyCredential::query()
                ->where('credential_hash', hash('sha256', $credential->rawId))
                ->firstOrFail();
            $user = $stored->user;
            $record = $this->credentialRecord($stored, $passkeys);

            $updatedRecord = AuthenticatorAssertionResponseValidator::create(
                $passkeys->ceremonyFactory()->requestCeremony()
            )->check(
                $record,
                $credential->response,
                $options,
                $passkeys->relyingPartyId(),
                $passkeys->userHandle($user),
            );

            DB::transaction(function () use ($stored, $updatedRecord, $serializer): void {
                $stored->update([
                    'credential_data' => Crypt::encryptString($serializer->serialize($updatedRecord, 'json')),
                    'last_used_at' => now(),
                ]);
            });

            return response()->json([
                'token' => $auth->issueToken($user),
                'user' => $auth->userPayload($user),
                'message' => __('Authentification par passkey réussie.'),
            ]);
        } catch (ModelNotFoundException) {
            return response()->json(['message' => __('Passkey inconnue ou révoquée.')], 422);
        } catch (Throwable $exception) {
            Log::notice('Passkey authentication rejected', ['exception' => $exception::class]);

            return response()->json(['message' => __('Authentification par passkey refusée.')], 422);
        }
    }

    private function startCeremony(
        string $purpose,
        ?User $user,
        string $optionsJson,
        PasskeyService $passkeys,
    ): JsonResponse {
        PasskeyCeremony::query()->where('expires_at', '<', now())->delete();
        $id = Str::random(48);
        PasskeyCeremony::query()->create([
            'id' => $id,
            'purpose' => $purpose,
            'user_id' => $user?->getKey(),
            'options_json' => Crypt::encryptString($optionsJson),
            'expires_at' => now()->addSeconds(self::CEREMONY_LIFETIME_SECONDS),
        ]);

        return response()->json([
            'ceremony_id' => $id,
            'options' => json_decode($optionsJson, true, flags: JSON_THROW_ON_ERROR),
        ]);
    }

    private function consumeCeremony(string $id, string $purpose, ?int $userId): PasskeyCeremony
    {
        $ceremony = DB::transaction(function () use ($id, $purpose, $userId): ?PasskeyCeremony {
            $ceremony = PasskeyCeremony::query()->lockForUpdate()->find($id);
            if ($ceremony === null || $ceremony->purpose !== $purpose || $ceremony->expires_at->isPast()) {
                $ceremony?->delete();
                return null;
            }
            if ($ceremony->user_id !== $userId) {
                $ceremony->delete();
                return null;
            }

            $ceremony->delete();

            return $ceremony;
        });
        if ($ceremony === null) {
            abort(422, 'Invalid, expired, or mismatched passkey ceremony.');
        }

        return $ceremony;
    }

    /** @return array{ceremony_id: string, credential: array<string, mixed>, name?: string} */
    private function validateCredentialResponse(Request $request, bool $includeName = false): array
    {
        $rules = [
            'ceremony_id' => ['required', 'string', 'min:32', 'max:64'],
            'credential' => ['required', 'array'],
            'credential.id' => ['required', 'string', 'max:2048'],
            'credential.type' => ['required', 'in:public-key'],
            'credential.rawId' => ['required', 'string', 'max:2048'],
            'credential.response' => ['required', 'array'],
            'credential.response.clientDataJSON' => ['required', 'string', 'max:32768'],
        ];
        if ($includeName) {
            $rules['name'] = ['nullable', 'string', 'max:80'];
        }

        return $request->validate($rules);
    }

    /** @param array<string, mixed> $data */
    private function loadCredential(array $data, PasskeyService $passkeys): PublicKeyCredential
    {
        return $passkeys->serializer()->deserialize(
            json_encode($data, JSON_THROW_ON_ERROR),
            PublicKeyCredential::class,
            'json',
        );
    }

    private function assertCredentialIdMatches(array $data, string $rawId): void
    {
        $receivedId = rtrim($data['id'], '=');
        $expectedId = Base64UrlSafe::encodeUnpadded($rawId);
        if (! hash_equals($expectedId, $receivedId)) {
            throw new \UnexpectedValueException('Credential ID and raw ID differ.');
        }
    }

    private function credentialRecord(PasskeyCredential $credential, PasskeyService $passkeys): CredentialRecord
    {
        return $passkeys->serializer()->deserialize(
            Crypt::decryptString($credential->credential_data),
            CredentialRecord::class,
            'json',
        );
    }
}
