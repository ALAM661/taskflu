<?php

return [
    'face_service_url' => env('FACE_SERVICE_URL', 'http://127.0.0.1:8016'),
    'face_match_threshold' => (float) env('FACE_MATCH_THRESHOLD', 0.363),
    'face_login_enabled' => (bool) env('FACE_LOGIN_ENABLED', false),
];
