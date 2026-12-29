<?php

return [
    // Demo seed endpoints are still guarded by local/testing environment checks.
    'demo_enabled' => (bool) env('PAYMENTS_DEMO_ENABLED', true),
    'checkout_enabled' => (bool) env('PAYMENTS_CHECKOUT_ENABLED', false),
    'crm_provider' => env('PAYMENTS_CRM_PROVIDER', 'unconfigured'),
    'stripe' => [
        'enabled' => (bool) env('STRIPE_CONNECT_ENABLED', false),
        // Server-only values. They are never returned by the payments API.
        'secret_key' => env('STRIPE_SECRET_KEY'),
        'webhook_secret' => env('STRIPE_CONNECT_WEBHOOK_SECRET'),
        'signature_tolerance_seconds' => (int) env('STRIPE_WEBHOOK_TOLERANCE', 300),
    ],
];
