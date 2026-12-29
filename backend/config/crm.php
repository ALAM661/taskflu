<?php

return [
    'default_environment' => env('CRM_DEFAULT_ENVIRONMENT', 'maroc'),
    'broker' => [
        'name' => env('CRM_BROKER_NAME', 'Carrez Conseil Assurances'),
        'address' => env('CRM_BROKER_ADDRESS', ''),
        'phone' => env('CRM_BROKER_PHONE', ''),
        'email' => env('CRM_BROKER_EMAIL', ''),
    ],
    'environments' => [
        'maroc' => [
            'connection' => 'crm_maroc',
            'timezone' => 'Africa/Casablanca',
        ],
        'france' => [
            'connection' => 'crm_france',
            'timezone' => 'Europe/Paris',
        ],
    ],
];
