<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Api\AuthController as MobileAuthController;
use App\Models\User;
use App\Services\FaceServiceClient;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Log;
use RuntimeException;

class FaceAuthController extends Controller
{
    public function status(Request $request): JsonResponse
    {
        $credential = $request->user()->faceCredential;

        return response()->json([
            'enabled' => $credential !== null,
            'updated_at' => $credential?->updated_at?->toIso8601String(),
        ]);
    }

    public function detect(Request $request, FaceServiceClient $client): JsonResponse
    {
        $validated = $request->validate([
            'image' => ['required', 'string', 'max:1048576'],
        ]);

        try {
            return response()->json($client->detect($validated['image']));
        } catch (RuntimeException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
                'detected' => false,
                'face_count' => 0,
                'faces' => [],
            ], 503);
        }
    }

    public function enroll(Request $request, FaceServiceClient $client): JsonResponse
    {
        $frames = $this->validatedFrames($request);

        try {
            $analysis = $client->analyze($frames, 'enroll');
        } catch (RuntimeException $exception) {
            return response()->json(['message' => $exception->getMessage()], 503);
        }

        if (! ($analysis['ok'] ?? false) || ! is_array($analysis['embedding'] ?? null)) {
            Log::info('Enrôlement facial Mobile refusé', $analysis['metrics'] ?? []);

            return response()->json([
                'message' => $analysis['reason'] ?? 'La vérification de vivacité a échoué. Recommencez.',
            ], 422);
        }

        $user = $request->user();
        $user->faceCredential()->updateOrCreate(
            ['user_id' => $user->id],
            [
                'encrypted_data' => Crypt::encryptString(json_encode([
                    'embedding' => $analysis['embedding'],
                    'enrolled_at' => now()->toIso8601String(),
                    'metrics' => $analysis['metrics'] ?? [],
                ], JSON_THROW_ON_ERROR)),
            ]
        );

        return response()->json([
            'enabled' => true,
            'message' => __('Visage enregistré avec succès. Votre référence est chiffrée.'),
        ]);
    }

    public function verify(Request $request, FaceServiceClient $client, MobileAuthController $auth): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'string', 'email', 'max:255'],
            'frames' => ['required', 'array', 'min:10', 'max:60'],
            'frames.*' => ['required', 'string', 'max:524288'],
        ]);

        $user = User::where('email', mb_strtolower($validated['email']))->first();
        $credential = $user?->faceCredential;

        if (! $user || ! $credential) {
            return response()->json([
                'verified' => false,
                'message' => __('Aucune référence faciale n’est activée pour ce compte.'),
            ], 422);
        }

        $analysisStartedAt = hrtime(true);

        try {
            $analysis = $client->analyze($validated['frames'], 'verify');
        } catch (RuntimeException $exception) {
            return response()->json(['message' => $exception->getMessage()], 503);
        }

        if (! ($analysis['ok'] ?? false) || ! is_array($analysis['embedding'] ?? null)) {
            Log::info('Connexion faciale Mobile refusée (vivacité)', array_merge(
                $analysis['metrics'] ?? [],
                [
                    'frames_received' => count($validated['frames']),
                    'analysis_ms' => round((hrtime(true) - $analysisStartedAt) / 1_000_000, 1),
                ]
            ));

            return response()->json([
                'verified' => false,
                'message' => $analysis['reason'] ?? 'La vérification de vivacité a échoué.',
            ], 422);
        }

        $similarity = $this->cosine($analysis['embedding'], $credential->embedding());
        $analysisMs = round((hrtime(true) - $analysisStartedAt) / 1_000_000, 1);

        if ($similarity < (float) config('bioauth.face_match_threshold')) {
            Log::info('Connexion faciale Mobile refusée (correspondance)', [
                'similarity' => round($similarity, 4),
                'frames_received' => count($validated['frames']),
                'analysis_ms' => $analysisMs,
            ]);

            return response()->json([
                'verified' => false,
                'message' => __('Visage non reconnu. Vérification échouée.'),
            ], 422);
        }

        $credential->update(['last_used_at' => now()]);
        Log::info('Connexion faciale Mobile vérifiée', [
            'frames_received' => count($validated['frames']),
            'analysis_ms' => $analysisMs,
        ]);

        if (! config('bioauth.face_login_enabled')) {
            return response()->json([
                'verified' => true,
                'login_enabled' => false,
                'message' => __('Visage vérifié. La connexion par visage reste désactivée pendant les tests.'),
            ]);
        }

        return response()->json([
            'verified' => true,
            'login_enabled' => true,
            'token' => $auth->issueToken($user),
            'user' => $auth->userPayload($user),
            'message' => __('Vérification réussie. Connexion autorisée.'),
        ]);
    }

    public function destroy(Request $request): JsonResponse
    {
        $request->user()->faceCredential()?->delete();

        return response()->json([
            'enabled' => false,
            'message' => __('La référence biométrique a été supprimée.'),
        ]);
    }

    /** @return list<string> */
    private function validatedFrames(Request $request): array
    {
        return $request->validate([
            'frames' => ['required', 'array', 'min:10', 'max:60'],
            'frames.*' => ['required', 'string', 'max:524288'],
        ])['frames'];
    }

    /** Embeddings normalisés SFace : leur produit scalaire est la similarité cosinus. */
    private function cosine(array $probe, array $reference): float
    {
        if (count($probe) !== count($reference) || $probe === []) {
            return 0.0;
        }

        $dot = 0.0;

        foreach ($probe as $index => $value) {
            $dot += (float) $value * (float) $reference[$index];
        }

        return $dot;
    }
}
