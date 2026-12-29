<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AdvisorContactController;
use App\Http\Controllers\FaceAuthController;
use App\Http\Controllers\PaymentsController;
use App\Http\Controllers\PasskeyController;
use App\Http\Controllers\StripePaymentWebhookController;
use Illuminate\Support\Facades\Route;

Route::post('/register', [AuthController::class, 'register'])
    ->middleware('throttle:10,1,register');

Route::post('/login', [AuthController::class, 'login'])
    ->middleware('throttle:10,1,login');

Route::middleware('auth:sanctum')->group(function () {


Route::patch('/user/profile', [AuthController::class, 'updateProfile'])
    ->middleware('throttle:10,1,profile-update');
    
    Route::get('/user', [AuthController::class, 'user']);
    Route::get('/user/advisor', [AdvisorContactController::class, 'show']);
    Route::post('/user/advisor/callbacks', [AdvisorContactController::class, 'requestCallback'])
        ->middleware('throttle:5,1,advisor-callback');
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/face/credential', [FaceAuthController::class, 'status']);

    Route::post('/face/enroll', [FaceAuthController::class, 'enroll'])
        ->middleware('throttle:5,1,face-enroll');

    Route::delete('/face/credential', [FaceAuthController::class, 'destroy'])
        ->middleware('throttle:5,1,face-delete');

    Route::get('/passkeys', [PasskeyController::class, 'index'])
        ->middleware('throttle:30,1,passkey-list');
    Route::post('/passkeys/register/options', [PasskeyController::class, 'registrationOptions'])
        ->middleware('throttle:5,1,passkey-register-options');
    Route::post('/passkeys/register', [PasskeyController::class, 'register'])
        ->middleware('throttle:5,1,passkey-register');
    Route::delete('/passkeys/{passkey}', [PasskeyController::class, 'destroy'])
        ->whereNumber('passkey')
        ->middleware('throttle:10,1,passkey-delete');
});

Route::post('/face/detect', [FaceAuthController::class, 'detect'])
    ->middleware('throttle:60,1,face-detect');

Route::post('/face/verify', [FaceAuthController::class, 'verify'])
    ->middleware('throttle:5,1,face-verify');

Route::post('/passkeys/auth/options', [PasskeyController::class, 'authenticationOptions'])
    ->middleware('throttle:30,1,passkey-auth-options');
Route::post('/passkeys/auth/complete', [PasskeyController::class, 'authenticate'])
    ->middleware('throttle:10,1,passkey-auth');

// Stripe's webhook is authenticated by its signature, not by a user Sanctum token.
Route::post('/payments/webhooks/stripe', StripePaymentWebhookController::class)
    ->name('payments.webhooks.stripe');

Route::middleware('auth:sanctum')->prefix('payments')->group(function () {
    Route::get('/summary', [PaymentsController::class, 'summary']);
    Route::get('/', [PaymentsController::class, 'index']);
    Route::get('/contracts', [PaymentsController::class, 'contracts']);
    Route::get('/schedules', [PaymentsController::class, 'schedules']);
    Route::post('/{payment}/checkout', [PaymentsController::class, 'checkout'])
        ->whereNumber('payment')
        ->middleware('throttle:5,1,payments-checkout');
    Route::get('/{payment}/receipt', [PaymentsController::class, 'receipt'])
        ->whereNumber('payment')
        ->middleware('throttle:10,1,payments-receipt');
});

// CARREZ AI - ASSISTANCE CLIENT

Route::post('/assistant/chat', [
    \App\Http\Controllers\Api\AssistantController::class,
    'chat'
])->middleware(['auth:sanctum', 'throttle:15,1']);

