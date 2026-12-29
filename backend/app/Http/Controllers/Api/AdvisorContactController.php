<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PaymentCustomerLink;
use App\Services\Crm\CrmAdvisorContactService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use InvalidArgumentException;
use Illuminate\Validation\Rule;
use Throwable;

class AdvisorContactController extends Controller
{
    private const TIME_SLOTS = [
        '09:00 – 12:00',
        '12:00 – 14:00',
        '14:00 – 17:00',
        '17:00 – 19:00',
    ];

    public function show(Request $request, CrmAdvisorContactService $crm): JsonResponse
    {
        $link = PaymentCustomerLink::query()
            ->where('user_id', $request->user()->getKey())
            ->first();

        if (! $this->hasTrustedCrmLink($link)) {
            return response()->json([
                'advisor' => null,
                'status' => 'unlinked',
                'environment' => null,
            ]);
        }

        try {
            $advisor = $crm->advisorFor($link);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Les informations CRM sont temporairement indisponibles.',
            ], 503);
        }

        return response()->json([
            'advisor' => $advisor,
            'status' => $advisor ? 'available' : 'advisor_unassigned',
            'environment' => $link->crm_environment,
        ]);
    }

    public function requestCallback(
        Request $request,
        CrmAdvisorContactService $crm,
    ): JsonResponse
    {
        $validated = $request->validate([
            'requested_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'time_slot' => ['required', 'string', Rule::in(self::TIME_SLOTS)],
        ]);

        $link = PaymentCustomerLink::query()
            ->where('user_id', $request->user()->getKey())
            ->first();

        if (! $this->hasTrustedCrmLink($link)) {
            return response()->json([
                'message' => 'Votre dossier n’est pas encore relié à un client CRM.',
            ], 409);
        }

        try {
            $crm->createCallback(
                $link,
                $validated['requested_date'],
                $validated['time_slot'],
            );
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Impossible de transmettre votre demande au CRM pour le moment.',
            ], 503);
        }

        return response()->json([
            'message' => 'Votre demande de rappel a été transmise à votre conseiller.',
        ], 201);
    }

    private function hasTrustedCrmLink(?PaymentCustomerLink $link): bool
    {
        return $link !== null
            && in_array($link->source, ['crm', 'carrez_pay_manager'], true)
            && is_string($link->crm_environment)
            && in_array($link->crm_environment, ['maroc', 'france'], true)
            && trim($link->crm_customer_reference) !== '';
    }
}
