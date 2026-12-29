<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use RuntimeException;

class FaceServiceClient
{
    /** @return array<string, mixed> */
    public function analyze(array $frames, string $purpose): array
    {
        return $this->post('/analyze', [
            'frames' => array_values($frames),
            'purpose' => $purpose,
        ], $purpose === 'verify' ? 20 : 45);
    }

    /** @return array{detected: bool, face_count: int, faces: list<array<string, mixed>>} */
    public function detect(string $image): array
    {
        return $this->post('/detect', ['image' => $image]);
    }

    /** @return array<string, mixed> */
    private function post(string $endpoint, array $payload, int $timeoutSeconds = 45): array
    {
        try {
            $response = Http::timeout($timeoutSeconds)
                ->acceptJson()
                ->post(rtrim(config('bioauth.face_service_url'), '/').$endpoint, $payload);
        } catch (\Throwable $exception) {
            report($exception);
            throw new RuntimeException(
                'Le service facial est indisponible. Vérifiez qu’il est démarré sur le port 8016.'
            );
        }

        if (! $response->successful()) {
            throw new RuntimeException(
                $response->status() === 422
                    ? 'Séquence faciale invalide. Recommencez la capture.'
                    : 'Le service facial a renvoyé une erreur ('.$response->status().').'
            );
        }

        $payload = $response->json();

        if (! is_array($payload)) {
            throw new RuntimeException('Réponse invalide du service facial.');
        }

        return $payload;
    }
}
