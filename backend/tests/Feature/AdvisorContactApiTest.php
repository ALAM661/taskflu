<?php

namespace Tests\Feature;

use App\Models\PaymentCustomerLink;
use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AdvisorContactApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        foreach (['crm_auth', 'crm_maroc', 'crm_france'] as $connection) {
            config(["database.connections.$connection" => [
                'driver' => 'sqlite',
                'database' => ':memory:',
                'prefix' => '',
                'foreign_key_constraints' => true,
            ]]);
            DB::purge($connection);
        }

        Schema::connection('crm_auth')->create('users', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->string('email');
            $table->string('phone')->nullable();
            $table->string('whatsapp')->nullable();
            $table->boolean('is_active')->default(true);
        });

        foreach (['crm_maroc', 'crm_france'] as $connection) {
            Schema::connection($connection)->create('clients', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->string('prenom')->nullable();
                $table->string('email')->nullable();
                $table->unsignedBigInteger('user_id')->nullable();
                $table->softDeletes();
            });
            Schema::connection($connection)->create('leads', function (Blueprint $table): void {
                $table->id();
                $table->unsignedBigInteger('client_id')->nullable();
                $table->unsignedBigInteger('agent_id')->nullable();
                $table->timestamps();
            });
            Schema::connection($connection)->create('events', function (Blueprint $table): void {
                $table->id();
                $table->string('title');
                $table->dateTime('start_date');
                $table->dateTime('end_date')->nullable();
                $table->unsignedBigInteger('user_id')->nullable();
                $table->unsignedBigInteger('lead_id')->nullable();
                $table->timestamps();
            });
        }
    }

    public function test_advisor_is_resolved_from_the_trusted_client_link_and_only_its_environment(): void
    {
        $customer = User::factory()->create();
        DB::connection('crm_auth')->table('users')->insert([
            ['id' => 41, 'name' => 'Conseiller Maroc', 'email' => 'advisor-ma@example.test', 'phone' => '+212600000001', 'whatsapp' => '+212600000001', 'is_active' => 1],
            ['id' => 41 + 1, 'name' => 'Conseiller France', 'email' => 'advisor-fr@example.test', 'phone' => '+33600000002', 'whatsapp' => null, 'is_active' => 1],
        ]);
        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client Maroc',
            'user_id' => 41,
        ]);
        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client France',
            'user_id' => 42,
        ]);
        $this->link($customer, '18', 'france');

        $this->getJson('/api/user/advisor')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/user/advisor')
            ->assertOk()
            ->assertJsonPath('status', 'available')
            ->assertJsonPath('environment', 'france')
            ->assertJsonPath('advisor.full_name', 'Conseiller France')
            ->assertJsonPath('advisor.phone', '+33600000002')
            ->assertJsonPath('advisor.email', 'advisor-fr@example.test')
            ->assertJsonPath('advisor.whatsapp', '')
            ->assertJsonMissing(['full_name' => 'Conseiller Maroc']);
    }

    public function test_missing_trusted_link_does_not_attempt_email_matching(): void
    {
        $customer = User::factory()->create([
            'email' => 'client@example.test',
        ]);
        DB::connection('crm_maroc')->table('clients')->insert([
            'name' => 'Même adresse e-mail',
            'email' => 'client@example.test',
            'user_id' => 41,
        ]);

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/user/advisor')
            ->assertOk()
            ->assertExactJson([
                'advisor' => null,
                'status' => 'unlinked',
                'environment' => null,
            ]);
    }

    public function test_inactive_or_unassigned_crm_advisor_is_not_exposed(): void
    {
        $customer = User::factory()->create();
        DB::connection('crm_auth')->table('users')->insert([
            'id' => 55,
            'name' => 'Conseiller inactif',
            'email' => 'inactive@example.test',
            'is_active' => 0,
        ]);
        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 27,
            'name' => 'Client CRM',
            'user_id' => 55,
        ]);
        $this->link($customer, '27', 'maroc');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/user/advisor')
            ->assertOk()
            ->assertJsonPath('advisor', null)
            ->assertJsonPath('status', 'advisor_unassigned');
    }

    public function test_callback_is_recorded_as_a_regional_crm_calendar_event_without_sending_messages(): void
    {
        $customer = User::factory()->create();
        DB::connection('crm_auth')->table('users')->insert([
            'id' => 61,
            'name' => 'Conseiller Maroc',
            'email' => 'advisor-ma@example.test',
            'is_active' => 1,
        ]);
        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 39,
            'name' => 'Nom CRM',
            'prenom' => 'Prénom CRM',
            'user_id' => 61,
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            'id' => 71,
            'client_id' => 39,
            'agent_id' => 61,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
        $this->link($customer, '39', 'maroc');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/user/advisor/callbacks', [
                'requested_date' => '2027-01-15',
                'time_slot' => '14:00 – 17:00',
            ])
            ->assertCreated()
            ->assertJsonPath(
                'message',
                'Votre demande de rappel a été transmise à votre conseiller.',
            );

        $this->assertDatabaseHas('events', [
            'title' => 'Rappel client demandé — Prénom CRM Nom CRM',
            'start_date' => '2027-01-15 14:00:00',
            'end_date' => '2027-01-15 17:00:00',
            'user_id' => 61,
            'lead_id' => 71,
        ], 'crm_maroc');
        $this->assertDatabaseCount('events', 0, 'crm_france');
    }

    public function test_callback_rejects_invalid_date_or_slot_and_unlinked_user(): void
    {
        $customer = User::factory()->create();
        $this->actingAs($customer, 'sanctum');

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => '2020-01-01',
            'time_slot' => '14:00 – 17:00',
        ])->assertUnprocessable();

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => '2027-01-15',
            'time_slot' => 'n’importe quand',
        ])->assertUnprocessable();

        $this->postJson('/api/user/advisor/callbacks', [
            'requested_date' => '2027-01-15',
            'time_slot' => '14:00 – 17:00',
        ])->assertStatus(409);

        $this->assertDatabaseCount('advisor_callback_requests', 0);
    }

    private function link(User $customer, string $reference, string $environment): PaymentCustomerLink
    {
        return PaymentCustomerLink::create([
            'user_id' => $customer->id,
            'crm_customer_reference' => $reference,
            'crm_environment' => $environment,
            'source' => 'crm',
        ]);
    }
}
