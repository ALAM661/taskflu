<?php

namespace Tests\Feature;

use App\Models\AdvisorAssignment;
use App\Models\AdvisorCallbackRequest;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdvisorContactApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_advisor_details_are_private_and_scoped_to_the_authenticated_customer(): void
    {
        $customer = User::factory()->create();
        $otherCustomer = User::factory()->create();
        AdvisorAssignment::create([
            'user_id' => $customer->id,
            'full_name' => 'Conseiller CRM',
            'title' => 'Conseiller clientèle',
            'email' => 'advisor@example.test',
            'phone' => '+33123456789',
            'whatsapp' => '+33123456789',
        ]);
        AdvisorAssignment::create([
            'user_id' => $otherCustomer->id,
            'full_name' => 'Autre conseiller',
            'email' => 'other@example.test',
        ]);

        $this->getJson('/api/user/advisor')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/user/advisor')
            ->assertOk()
            ->assertJsonPath('advisor.full_name', 'Conseiller CRM')
            ->assertJsonPath('advisor.email', 'advisor@example.test')
            ->assertJsonMissing(['full_name' => 'Autre conseiller']);
    }

    public function test_unassigned_customer_sees_no_advisor_and_cannot_request_a_callback(): void
    {
        $customer = User::factory()->create();
        $this->actingAs($customer, 'sanctum');

        $this->getJson('/api/user/advisor')
            ->assertOk()
            ->assertExactJson(['advisor' => null]);

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => now()->addDay()->toDateString(),
            'time_slot' => '09:00 – 12:00',
        ])->assertStatus(409);

        $this->assertDatabaseCount('advisor_callback_requests', 0);
    }

    public function test_callback_request_is_persisted_for_the_customer_and_assigned_advisor(): void
    {
        $customer = User::factory()->create();
        $advisor = AdvisorAssignment::create([
            'user_id' => $customer->id,
            'full_name' => 'Conseiller CRM',
        ]);
        $date = now()->addDay()->toDateString();

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/user/advisor/callbacks', [
                'requested_date' => $date,
                'time_slot' => '14:00 – 17:00',
            ])
            ->assertCreated()
            ->assertJsonPath('message', 'Votre demande de rappel a bien été enregistrée.');

        $this->assertDatabaseHas('advisor_callback_requests', [
            'user_id' => $customer->id,
            'advisor_assignment_id' => $advisor->id,
            'requested_date' => $date.' 00:00:00',
            'time_slot' => '14:00 – 17:00',
            'status' => 'pending',
        ]);
        $this->assertSame(1, AdvisorCallbackRequest::count());
    }

    public function test_callback_request_rejects_dates_in_the_past_and_unknown_time_slots(): void
    {
        $customer = User::factory()->create();
        AdvisorAssignment::create([
            'user_id' => $customer->id,
            'full_name' => 'Conseiller CRM',
        ]);
        $this->actingAs($customer, 'sanctum');

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => now()->subDay()->toDateString(),
            'time_slot' => '14:00 – 17:00',
        ])->assertUnprocessable();

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => now()->addDay()->toDateString(),
            'time_slot' => 'n’importe quand',
        ])->assertUnprocessable();

        $this->assertDatabaseCount('advisor_callback_requests', 0);
    }
}
