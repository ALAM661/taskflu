<?php

namespace App\Http\Controllers;

use App\Models\Payment;
use App\Models\PaymentWebhookEvent;
use App\Services\StripeWebhookVerifier;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use JsonException;

class StripePaymentWebhookController extends Controller
{
    public function __invoke(Request $request, StripeWebhookVerifier $verifier): JsonResponse
    {
        $secret = (string) config('payments.stripe.webhook_secret');
        if ($secret === '') {
            return response()->json(['message' => __('Webhook Stripe non configuré.')], 503);
        }

        $rawPayload = $request->getContent();
        if (! $verifier->verify($request, $rawPayload, $secret)) {
            return response()->json(['message' => __('Signature webhook invalide.')], 400);
        }

        try {
            $event = json_decode($rawPayload, true, flags: JSON_THROW_ON_ERROR);
        } catch (JsonException) {
            return response()->json(['message' => __('Payload webhook invalide.')], 400);
        }

        $eventId = $event['id'] ?? null;
        $eventType = $event['type'] ?? null;
        if (! is_string($eventId) || ! is_string($eventType) || empty($event['data']['object'])) {
            return response()->json(['message' => __('Événement Stripe incomplet.')], 400);
        }

        $accountId = is_string($event['account'] ?? null) ? $event['account'] : null;

        try {
            DB::transaction(function () use ($eventId, $eventType, $accountId, $event): void {
                $record = PaymentWebhookEvent::create([
                    'stripe_event_id' => $eventId,
                    'event_type' => $eventType,
                    'stripe_connected_account_id' => $accountId,
                ]);

                $this->applyEvent($eventType, $accountId, $event['data']['object']);
                $record->update(['processed_at' => now()]);
            });
        } catch (QueryException $exception) {
            if (PaymentWebhookEvent::query()->where('stripe_event_id', $eventId)->exists()) {
                return response()->json(['received' => true, 'duplicate' => true]);
            }

            report($exception);

            return response()->json(['message' => __('Événement non traité.')], 500);
        } catch (\Throwable $exception) {
            report($exception);
            Log::warning('Échec du traitement du webhook de paiement.', [
                'event_id' => $eventId,
                'event_type' => $eventType,
            ]);

            return response()->json(['message' => __('Événement non traité.')], 500);
        }

        return response()->json(['received' => true, 'duplicate' => false]);
    }

    private function applyEvent(string $eventType, ?string $accountId, array $object): void
    {
        if ($accountId === null || $accountId === '') {
            return;
        }

        $paymentIntentId = match ($eventType) {
            'payment_intent.succeeded', 'payment_intent.payment_failed' => $object['id'] ?? null,
            'charge.refunded' => $object['payment_intent'] ?? null,
            default => null,
        };

        if (! is_string($paymentIntentId) || $paymentIntentId === '') {
            return;
        }

        $payment = Payment::query()
            ->where('stripe_payment_intent_id', $paymentIntentId)
            ->whereHas('customerLink', fn ($query) => $query->where('stripe_connected_account_id', $accountId))
            ->first();

        if (! $payment) {
            return;
        }

        if ($eventType === 'payment_intent.succeeded') {
            $amountReceived = $object['amount_received'] ?? $object['amount'] ?? null;
            $currency = strtolower((string) ($object['currency'] ?? ''));
            $expectedAmount = (int) round(((float) $payment->amount) * 100);

            if ((int) $amountReceived !== $expectedAmount || $currency !== strtolower($payment->currency)) {
                Log::warning('Événement Stripe ignoré : montant ou devise différents du paiement CRM.', [
                    'event_type' => $eventType,
                    'payment_id' => $payment->id,
                ]);

                return;
            }

            $payment->update(['status' => 'paid', 'paid_at' => now()]);

            return;
        }

        if ($eventType === 'payment_intent.payment_failed') {
            $payment->update(['status' => 'failed']);

            return;
        }

        if ($eventType === 'charge.refunded') {
            $amountRefunded = (int) ($object['amount_refunded'] ?? 0);
            $expectedAmount = (int) round(((float) $payment->amount) * 100);
            if ($amountRefunded >= $expectedAmount) {
                $payment->update(['status' => 'refunded']);
            }
        }
    }
}
