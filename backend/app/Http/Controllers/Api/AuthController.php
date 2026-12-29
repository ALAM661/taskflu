<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'first_name' => ['required', 'string', 'max:100'],
            'last_name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'confirmed', Password::min(12)],
        ]);

        $user = User::create([
            'name' => trim($validated['first_name'].' '.$validated['last_name']),
            'email' => mb_strtolower($validated['email']),
            'password' => $validated['password'],
        ]);

        return response()->json([
            'message' => __('Votre compte a été créé avec succès.'),
            'user' => $this->userPayload($user),
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'string', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::where('email', mb_strtolower($validated['email']))->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'message' => __('Adresse e-mail ou mot de passe incorrect.'),
            ], 422);
        }

        return response()->json([
            'token' => $this->issueToken($user),
            'user' => $this->userPayload($user),
        ]);
    }

    public function user(Request $request): JsonResponse
    {
        return response()->json(['user' => $this->userPayload($request->user())]);
    }



    public function updateProfile(Request $request): JsonResponse
{
    $validated = $request->validate([
        'name' => ['required', 'string', 'max:255'],
        'phone' => [
                'nullable',
                'string',
                'max:16',
                'regex:/^\+?[0-9]{8,15}$/',
        ],
        'address' => ['nullable', 'string', 'max:500'],
    ]);

    $user = $request->user();

    $user->update($validated);

    return response()->json([
        'message' => 'Votre profil a été modifié avec succès.',
        'user' => $this->userPayload($user->fresh()),
    ]);
}

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => __('Session fermée.')]);
    }

    public function issueToken(User $user): string
    {
        $expiration = config('sanctum.expiration', 60);
        $expiresAt = $expiration ? now()->addMinutes((int) $expiration) : null;

        return $user->createToken('carrez-connect-mobile', ['*'], $expiresAt)->plainTextToken;
    }

    /** @return array{first_name: string, last_name: string, email: string, phone: string, contract_number: string} */
    public function userPayload(User $user): array
    {
        $parts = preg_split('/\s+/', trim($user->name), 2) ?: [];

        return [
            'first_name' => $parts[0] ?? '',
            'last_name' => $parts[1] ?? '',
                'email' => $user->email,
                'phone' => $user->phone ?? '',
                'address' => $user->address ?? '',
                'contract_number' => '',
        ];
    }
}
