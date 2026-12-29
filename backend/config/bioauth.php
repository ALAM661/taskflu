<?php

return [
    'face_service_url' => env('FACE_SERVICE_URL', 'http://127.0.0.1:8016'),
    'face_match_threshold' => (float) env('FACE_MATCH_THRESHOLD', 0.363),
    'face_login_enabled' => (bool) env('FACE_LOGIN_ENABLED', false),
    'webauthn_rp_id' => env('WEBAUTHN_RP_ID', 'localhost'),
    'webauthn_allowed_origins' => array_values(array_filter(array_map(
        'trim',
        explode(',', env(
            'WEBAUTHN_ALLOWED_ORIGINS',
            'http://localhost:8080,http://localhost:8081'
        ))
    ))),
];
