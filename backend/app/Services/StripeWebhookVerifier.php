<?php

namespace App\Services;

use Illuminate\Http\Request;

class StripeWebhookVerifier
{
    public function verify(Request $request, string $payload, string $secret): bool
    {
        $header = $request->header('Stripe-Signature');
        if (! is_string($header) || $header === '' || $secret === '') {
            return false;
        }

        $timestamp = null;
        $signatures = [];
        foreach (explode(',', $header) as $component) {
            [$key, $value] = array_pad(explode('=', trim($component), 2), 2, null);
            if ($key === 't' && $value !== null) {
                $timestamp = $value;
            } elseif ($key === 'v1' && $value !== null) {
                $signatures[] = $value;
            }
        }

        if (! ctype_digit((string) $timestamp) || $signatures === []) {
            return false;
        }

        $tolerance = (int) config('payments.stripe.signature_tolerance_seconds', 300);
        if (abs(now()->timestamp - (int) $timestamp) > $tolerance) {
            return false;
        }

        $expected = hash_hmac('sha256', $timestamp.'.'.$payload, $secret);
        foreach ($signatures as $signature) {
            if (hash_equals($expected, $signature)) {
                return true;
            }
        }

        return false;
    }
}
