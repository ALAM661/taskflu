<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AdvisorAssignment;
use App\Models\AdvisorCallbackRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdvisorContactController extends Controller
{
    private const TIME_SLOTS = [
        '09:00 – 12:00',
        '12:00 – 14:00',
        '14:00 – 17:00',
        '17:00 – 19:00',
    ];

    public function show(Request $request): JsonResponse
    {
        $advisor = AdvisorAssignment::query()
            ->where('user_id', $request->user()->getKey())
            ->first();

        return response()->json([
            'advisor' => $advisor ? [
                'full_name' => $advisor->full_name,
                'title' => $advisor->title,
                'email' => $advisor->email,
                'phone' => $advisor->phone,
                'whatsapp' => $advisor->whatsapp,
            ] : null,
        ]);
    }

    public function requestCallback(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'requested_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'time_slot' => ['required', 'string', Rule::in(self::TIME_SLOTS)],
        ]);

        $advisor = AdvisorAssignment::query()
            ->where('user_id', $request->user()->getKey())
            ->first();

        if (! $advisor) {
            return response()->json([
                'message' => 'Aucun conseiller n’est associé à votre compte.',
            ], 409);
        }

        AdvisorCallbackRequest::create([
            'user_id' => $request->user()->getKey(),
            'advisor_assignment_id' => $advisor->getKey(),
            'requested_date' => $validated['requested_date'],
            'time_slot' => $validated['time_slot'],
            'status' => 'pending',
        ]);

        return response()->json([
            'message' => 'Votre demande de rappel a bien été enregistrée.',
        ], 201);
    }
}
