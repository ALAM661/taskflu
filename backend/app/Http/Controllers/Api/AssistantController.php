<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\CarrezAssistantService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;
use Throwable;

class AssistantController extends Controller
{
    public function chat(
        Request $request,
        CarrezAssistantService $assistant
    ): JsonResponse {
        $data = $request->validate([
            'message' => 'required|string|max:2000',
            'history' => 'sometimes|array|max:10',
            'history.*.role' => 'required|in:user,assistant',
            'history.*.content' => 'required|string|max:4000',
        ]);

        try {
            $answer = $assistant->chat(
                $data['message'],
                $data['history'] ?? []
            );

            return response()->json([
                'success' => true,
                'reply' => $answer,
            ]);

        } catch (Throwable $e) {
            Log::warning('Carrez AI unavailable', [
                'type' => get_class($e),
            ]);

            return response()->json([
                'success' => false,
                'message' => 'Assistant temporairement indisponible.',
            ], 503);
        }
    }
}
