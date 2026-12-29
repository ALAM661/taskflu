<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\FaceAuthController;
use App\Http\Controllers\PaymentsController;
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
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/face/credential', [FaceAuthController::class, 'status']);

    Route::post('/face/enroll', [FaceAuthController::class, 'enroll'])
        ->middleware('throttle:5,1,face-enroll');

    Route::delete('/face/credential', [FaceAuthController::class, 'destroy'])
        ->middleware('throttle:5,1,face-delete');
});

Route::post('/face/detect', [FaceAuthController::class, 'detect'])
    ->middleware('throttle:60,1,face-detect');

Route::post('/face/verify', [FaceAuthController::class, 'verify'])
    ->middleware('throttle:5,1,face-verify');

// Stripe's webhook is authenticated by its signature, not by a user Sanctum token.
Route::post('/payments/webhooks/stripe', StripePaymentWebhookController::class)
    ->name('payments.webhooks.stripe');

Route::middleware('auth:sanctum')->prefix('payments')->group(function () {
    Route::get('/summary', [PaymentsController::class, 'summary']);
    Route::get('/', [PaymentsController::class, 'index']);
    Route::get('/contracts', [PaymentsController::class, 'contracts']);
    Route::get('/schedules', [PaymentsController::class, 'schedules']);
    Route::post('/demo-data', [PaymentsController::class, 'createDemoData'])
        ->middleware('throttle:3,1,payments-demo');
    Route::post('/{payment}/checkout', [PaymentsController::class, 'checkout'])
        ->whereNumber('payment')
        ->middleware('throttle:5,1,payments-checkout');
    Route::get('/{payment}/receipt', [PaymentsController::class, 'receipt'])
        ->whereNumber('payment')
        ->middleware('throttle:10,1,payments-receipt');
});
