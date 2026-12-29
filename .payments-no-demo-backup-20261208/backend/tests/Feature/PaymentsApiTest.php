<?php

namespace Tests\Feature;

use App\Models\Payment;
use App\Models\PaymentCustomerLink;
use App\Models\PaymentWebhookEvent;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PaymentsApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_payment_api_is_private_and_scoped_to_the_authenticated_customer_link(): void
    {
        $customer = User::factory()->create();
        $otherCustomer = User::factory()->create();
        $customerLink = $this->customerLink($customer, 'CRM-CLIENT-A');
        $otherLink = $this->customerLink($otherCustomer, 'CRM-CLIENT-B');
        $ownPayment = $this->payment($customerLink, 'CRM-CONTRACT-A', 'CRM-PAY-A');
        $foreignPayment = $this->payment($otherLink, 'CRM-CONTRACT-B', 'CRM-PAY-B');

        $this->getJson('/api/payments')->assertUnauthorized();
        $this->getJson('/api/payments/summary')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/payments')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $ownPayment->id)
            ->assertJsonMissing(['id' => $foreignPayment->id]);

        $this->getJson('/api/payments/summary')
            ->assertOk()
            ->assertJsonPath('payment_count', 1);

        $this->getJson('/api/payments/'.$foreignPayment->id.'/receipt')->assertNotFound();
        $this->postJson('/api/payments/'.$foreignPayment->id.'/checkout')->assertNotFound();
    }

    public function test_contract_status_and_schedule_filters_return_only_matching_customer_rows(): void
    {
        $user = User::factory()->create();
        $link = $this->customerLink($user, 'CRM-FILTER-CUSTOMER');
        $this->payment($link, 'CRM-CONTRACT-A', 'CRM-FILTER-PAID', [
            'status' => 'paid',
            'paid_at' => now(),
        ]);
        $this->payment($link, 'CRM-CONTRACT-A', 'CRM-FILTER-INSTALLMENT', [
            'payment_type' => 'installment',
            'installment_number' => 1,
            'installment_count' => 3,
        ]);
        $this->payment($link, 'CRM-CONTRACT-B', 'CRM-FILTER-OVERDUE', [
            'status' => 'overdue',
            'due_at' => now()->subDay(),
        ]);

        $this->actingAs($user, 'sanctum');
        $this->getJson('/api/payments?contract_reference=CRM-CONTRACT-A')
            ->assertOk()
            ->assertJsonCount(2, 'data');
        $this->getJson('/api/payments?status=overdue')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.contract_reference', 'CRM-CONTRACT-B');
        $this->getJson('/api/payments/schedules?contract_reference=CRM-CONTRACT-A')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.payment_type', 'installment');
        $this->getJson('/api/payments/contracts')
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    public function test_local_demo_payments_are_explicit_and_checkout_never_charges(): void
    {
        config([
            'payments.demo_enabled' => true,
            'payments.checkout_enabled' => false,
            'payments.stripe.enabled' => false,
        ]);
        Http::fake();

        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum');

        $this->postJson('/api/payments/demo-data')
            ->assertCreated()
            ->assertJsonPath('created', true);

        $this->assertDatabaseHas('payment_customer_links', [
            'user_id' => $user->id,
            'crm_customer_reference' => 'DEMO-CUSTOMER-'.$user->id,
            'source' => 'demo',
        ]);
        $this->assertDatabaseCount('payments', 6);

        $summary = $this->getJson('/api/payments/summary')
            ->assertOk()
            ->assertJsonPath('is_demo', true)
            ->assertJsonPath('demo_available', false);

        $this->assertGreaterThan(0, $summary->json('remaining'));

        $pending = Payment::query()->where('status', 'pending')->firstOrFail();
        $this->postJson('/api/payments/'.$pending->id.'/checkout')
            ->assertStatus(409)
            ->assertJsonPath('available', false)
            ->assertJsonPath('mode', 'test')
            ->assertJsonPath('message', 'Le paiement en ligne n’est pas connecté. Aucun débit n’a été effectué.');

        $this->assertSame('pending', $pending->fresh()->status);
        Http::assertNothingSent();
    }

    public function test_demo_data_route_is_disabled_outside_local_or_test_environments(): void
    {
        $this->app->detectEnvironment(fn () => 'production');
        config(['payments.demo_enabled' => true]);
        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/payments/demo-data')
            ->assertStatus(409);

        $this->assertDatabaseCount('payment_customer_links', 0);
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_receipt_download_requires_ownership_and_stays_on_private_storage(): void
    {
        Storage::fake('local');
        $customer = User::factory()->create();
        $otherCustomer = User::factory()->create();
        $link = $this->customerLink($customer, 'CRM-RECEIPT-A');
        $otherLink = $this->customerLink($otherCustomer, 'CRM-RECEIPT-B');
        $ownPayment = $this->payment($link, 'CRM-RECEIPT-CONTRACT-A', 'CRM-RECEIPT-PAY-A');
        $foreignPayment = $this->payment($otherLink, 'CRM-RECEIPT-CONTRACT-B', 'CRM-RECEIPT-PAY-B');

        Storage::disk('local')->put('receipts/sample.pdf', '%PDF-1.4 demo receipt');
        $ownPayment->update(['receipt_path' => 'receipts/sample.pdf']);
        $foreignPayment->update(['receipt_path' => 'receipts/sample.pdf']);

        $this->actingAs($customer, 'sanctum')
            ->get('/api/payments/'.$ownPayment->id.'/receipt')
            ->assertOk()
            ->assertDownload('Carrez-justificatif-'.$ownPayment->id.'.pdf');

        $this->getJson('/api/payments/'.$foreignPayment->id.'/receipt')->assertNotFound();
        $this->assertFalse(Storage::disk('public')->exists('receipts/sample.pdf'));
    }

    public function test_stripe_webhook_signature_is_verified_and_duplicate_events_are_idempotent(): void
    {
        config([
            'payments.stripe.webhook_secret' => 'whsec-local-test-only',
            'payments.stripe.signature_tolerance_seconds' => 300,
        ]);

        $user = User::factory()->create();
        $link = $this->customerLink($user, 'CRM-STRIPE-CUSTOMER', 'acct_test_carrez_123');
        $payment = $this->payment($link, 'CRM-STRIPE-CONTRACT', 'CRM-STRIPE-PAYMENT', [
            'stripe_payment_intent_id' => 'pi_test_carrez_123',
            'status' => 'pending',
        ]);

        $timestamp = (string) now()->timestamp;
        $payload = json_encode([
            'id' => 'evt_test_carrez_123',
            'type' => 'payment_intent.succeeded',
            'account' => 'acct_test_carrez_123',
            'data' => ['object' => [
                'id' => 'pi_test_carrez_123',
                'amount_received' => 4250,
                'currency' => 'eur',
            ]],
        ], JSON_THROW_ON_ERROR);
        $signature = hash_hmac('sha256', $timestamp.'.'.$payload, 'whsec-local-test-only');

        $first = $this->callStripeWebhook($payload, "t={$timestamp},v1={$signature}")
            ->assertOk()
            ->assertJsonPath('duplicate', false);
        $this->assertSame('paid', $payment->fresh()->status);
        $this->assertNotNull($payment->fresh()->paid_at);

        $this->callStripeWebhook($payload, "t={$timestamp},v1={$signature}")
            ->assertOk()
            ->assertJsonPath('duplicate', true);

        $this->assertDatabaseCount('payment_webhook_events', 1);
        $this->assertSame('evt_test_carrez_123', PaymentWebhookEvent::firstOrFail()->stripe_event_id);
        $this->assertSame(200, $first->status());
    }

    public function test_invalid_or_stale_stripe_webhooks_are_rejected_without_recording_events(): void
    {
        config([
            'payments.stripe.webhook_secret' => 'whsec-local-test-only',
            'payments.stripe.signature_tolerance_seconds' => 300,
        ]);

        $payload = json_encode([
            'id' => 'evt_invalid_signature',
            'type' => 'payment_intent.succeeded',
            'data' => ['object' => ['id' => 'pi_unknown']],
        ], JSON_THROW_ON_ERROR);

        $this->callStripeWebhook($payload, 't='.now()->timestamp.',v1=invalid')
            ->assertBadRequest();

        $staleTimestamp = (string) now()->subHour()->timestamp;
        $staleSignature = hash_hmac(
            'sha256',
            $staleTimestamp.'.'.$payload,
            'whsec-local-test-only'
        );
        $this->callStripeWebhook($payload, "t={$staleTimestamp},v1={$staleSignature}")
            ->assertBadRequest();

        $this->assertDatabaseCount('payment_webhook_events', 0);
    }

    private function customerLink(
        User $user,
        string $crmReference,
        ?string $stripeAccount = null
    ): PaymentCustomerLink {
        return PaymentCustomerLink::create([
            'user_id' => $user->id,
            'crm_customer_reference' => $crmReference,
            'source' => 'crm',
            'stripe_connected_account_id' => $stripeAccount,
        ]);
    }

    private function payment(
        PaymentCustomerLink $link,
        string $contractReference,
        string $paymentReference,
        array $overrides = []
    ): Payment {
        return Payment::create(array_merge([
            'payment_customer_link_id' => $link->id,
            'crm_payment_reference' => $paymentReference,
            'contract_reference' => $contractReference,
            'contract_label' => 'Contrat de test',
            'payment_type' => 'classic',
            'amount' => 42.50,
            'currency' => 'EUR',
            'status' => 'pending',
            'due_at' => now()->addDays(7),
            'is_demo' => false,
        ], $overrides));
    }

    private function callStripeWebhook(string $payload, string $signature)
    {
        return $this->call(
            'POST',
            '/api/payments/webhooks/stripe',
            [],
            [],
            [],
            [
                'CONTENT_TYPE' => 'application/json',
                'HTTP_STRIPE_SIGNATURE' => $signature,
            ],
            $payload
        );
    }
}
