<?php

namespace Tests\Feature;

use App\Models\PaymentCustomerLink;
use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ClaimsApiTest extends TestCase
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

        Storage::fake('crm_documents_maroc');
        Storage::fake('crm_documents_france');

        foreach (['crm_maroc', 'crm_france'] as $connection) {
            Schema::connection($connection)->create('clients', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->string('prenom')->nullable();
                $table->string('email')->nullable();
                $table->unsignedBigInteger('user_id')->nullable();
                $table->timestamps();
                $table->softDeletes();
            });

            Schema::connection($connection)->create('forms', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->timestamps();
            });

            Schema::connection($connection)->create('leads', function (Blueprint $table): void {
                $table->id();
                $table->unsignedBigInteger('client_id')->nullable();
                $table->unsignedBigInteger('form_id')->nullable();
                $table->unsignedBigInteger('status_id')->nullable();
                $table->unsignedBigInteger('agent_id')->nullable();
                $table->timestamps();
            });

            Schema::connection($connection)->create('fields', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->string('type');
                $table->string('value')->nullable();
                $table->boolean('required')->default(false);
                $table->unsignedBigInteger('form_id')->nullable();
                $table->string('label')->nullable();
                $table->string('fieldid')->nullable();
                $table->timestamps();
            });

            Schema::connection($connection)->create('field_lead', function (Blueprint $table): void {
                $table->id();
                $table->unsignedBigInteger('lead_id');
                $table->unsignedBigInteger('field_id');
                $table->text('value');
                $table->boolean('received')->default(false);
                $table->timestamp('received_at')->nullable();
                $table->timestamps();
            });

            Schema::connection($connection)->create('types', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->timestamps();
            });

            Schema::connection($connection)->create('reclamation_statuses', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
                $table->timestamps();
            });

            Schema::connection($connection)->create('reclamations', function (Blueprint $table): void {
                $table->id();
                $table->string('subject');
                $table->text('description');
                $table->string('source');
                $table->timestamp('treat_before')->nullable();
                $table->unsignedBigInteger('type_id')->nullable();
                $table->unsignedBigInteger('lead_id')->nullable();
                $table->unsignedBigInteger('status_id')->nullable();
                $table->text('resume')->nullable();
                $table->string('name')->nullable();
                $table->string('partenaire')->nullable();
                $table->string('refrence_dossier')->nullable();
                $table->unsignedBigInteger('user_id')->nullable();
                $table->string('action_entreprise')->nullable();
                $table->date('reponse_date')->nullable();
                $table->string('observations')->nullable();
                $table->string('niveau')->nullable()->default('niveau_0');
                $table->timestamps();
            });
        }
    }

    public function test_unlinked_user_gets_an_empty_overview_and_cannot_declare_a_claim(): void
    {
        $customer = User::factory()->create();

        $this->getJson('/api/claims')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/claims')
            ->assertOk()
            ->assertExactJson([
                'data' => [],
                'contracts' => [],
                'claim_types' => [],
                'meta' => [
                    'crm_connected' => false,
                    'total' => 0,
                    'in_progress' => 0,
                    'waiting' => 0,
                    'closed' => 0,
                ],
            ]);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [
                'contract_id' => 1,
                'claim_type_id' => 1,
                'incident_date' => now()->subDay()->toDateString(),
                'location' => 'Casablanca',
                'description' => 'Description suffisamment longue.',
            ])
            ->assertStatus(409);
    }

    public function test_claims_contracts_and_stats_are_scoped_to_the_linked_client_and_environment(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            ['id' => 18, 'name' => 'Client France', 'prenom' => 'Camille', 'email' => null, 'user_id' => null, 'deleted_at' => null],
            ['id' => 19, 'name' => 'Autre Client France', 'prenom' => null, 'email' => null, 'user_id' => null, 'deleted_at' => null],
        ]);
        DB::connection('crm_france')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
            ['id' => 11, 'name' => 'Accompagnement en cas de sinistre'],
            ['id' => 12, 'name' => 'Service client'],
        ]);
        DB::connection('crm_france')->table('reclamation_statuses')->insert([
            ['id' => 1, 'name' => 'Nouvelle'],
            ['id' => 2, 'name' => 'En attente'],
            ['id' => 3, 'name' => 'Résolu cloturé'],
            ['id' => 4, 'name' => 'En traitement'],
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
            ['id' => 2, 'name' => 'Moto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
            ['id' => 73, 'client_id' => 18, 'form_id' => 2, 'status_id' => 46],
            ['id' => 74, 'client_id' => 19, 'form_id' => 1, 'status_id' => 1],
        ]);
        DB::connection('crm_france')->table('fields')->insert([
            ['id' => 1, 'name' => 'partenaire', 'type' => 'text', 'form_id' => 1, 'required' => false],
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            'lead_id' => 72,
            'field_id' => 1,
            'value' => 'Wafa Assurance',
            'received' => true,
            'received_at' => now(),
        ]);

        $now = now();
        DB::connection('crm_france')->table('reclamations')->insert([
            [
                'id' => 1,
                'subject' => 'Sinistre auto',
                'description' => "Déclaration de sinistre depuis l’application mobile Carrez Connect\n\nDate du sinistre : 2026-12-20\nLieu du sinistre : Casablanca\nDescription du sinistre :\nChoc arrière",
                'source' => 'email',
                'type_id' => 10,
                'lead_id' => 72,
                'status_id' => 1,
                'refrence_dossier' => 'SIN-FR-1',
                'created_at' => $now->copy()->subDay(),
                'updated_at' => $now->copy()->subDay(),
            ],
            [
                'id' => 2,
                'subject' => 'Accompagnement',
                'description' => 'Accompagnement dossier',
                'source' => 'email',
                'type_id' => 11,
                'lead_id' => 72,
                'status_id' => 2,
                'refrence_dossier' => 'SIN-FR-2',
                'created_at' => $now->copy()->subDays(2),
                'updated_at' => $now->copy()->subDays(2),
            ],
            [
                'id' => 3,
                'subject' => 'Sinistre clôturé',
                'description' => 'Dossier clôturé',
                'source' => 'email',
                'type_id' => 10,
                'lead_id' => 72,
                'status_id' => 3,
                'refrence_dossier' => 'SIN-FR-3',
                'created_at' => $now->copy()->subDays(3),
                'updated_at' => $now->copy()->subDays(3),
            ],
            [
                'id' => 4,
                'subject' => 'Demande non sinistre',
                'description' => 'Autre type',
                'source' => 'email',
                'type_id' => 12,
                'lead_id' => 72,
                'status_id' => 1,
                'refrence_dossier' => 'REC-FR-4',
                'created_at' => $now,
                'updated_at' => $now,
            ],
            [
                'id' => 5,
                'subject' => 'Sinistre autre client',
                'description' => 'Ne doit pas fuiter',
                'source' => 'email',
                'type_id' => 10,
                'lead_id' => 74,
                'status_id' => 1,
                'refrence_dossier' => 'SIN-FR-5',
                'created_at' => $now,
                'updated_at' => $now,
            ],
        ]);

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client Maroc',
            'prenom' => 'Youssef',
        ]);
        DB::connection('crm_maroc')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
        ]);
        DB::connection('crm_maroc')->table('reclamation_statuses')->insert([
            ['id' => 1, 'name' => 'Nouvelle'],
        ]);
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 1, 'name' => 'Moto'],
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            ['id' => 91, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
        ]);
        DB::connection('crm_maroc')->table('reclamations')->insert([
            'id' => 1,
            'subject' => 'Sinistre Maroc',
            'description' => 'Ne doit pas fuiter',
            'source' => 'email',
            'type_id' => 10,
            'lead_id' => 91,
            'status_id' => 1,
            'refrence_dossier' => 'SIN-MA-1',
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $response = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/claims')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.total', 3)
            ->assertJsonPath('meta.in_progress', 1)
            ->assertJsonPath('meta.waiting', 1)
            ->assertJsonPath('meta.closed', 1)
            ->assertJsonCount(1, 'contracts')
            ->assertJsonPath('contracts.0.id', 72)
            ->assertJsonPath('contracts.0.label', 'Auto · Wafa Assurance · Dossier #72')
            ->assertJsonCount(2, 'claim_types')
            ->assertJsonPath('claim_types.0.id', 10)
            ->assertJsonPath('claim_types.0.name', 'Sinistres')
            ->assertJsonPath('claim_types.1.id', 11)
            ->assertJsonMissing(['subject' => 'Demande non sinistre'])
            ->assertJsonMissing(['subject' => 'Sinistre autre client'])
            ->assertJsonMissing(['subject' => 'Sinistre Maroc'])
            ->assertJsonMissing(['subject' => 'Sinistre clôturé Moto']);

        $this->assertSame('SIN-FR-1', $response->json('data.0.reference'));
        $this->assertSame('Sinistres', $response->json('data.0.claim_type'));
        $this->assertSame('progress', $response->json('data.0.status_category'));
        $this->assertSame('2026-12-20', $response->json('data.0.incident_date'));
        $this->assertSame('Casablanca', $response->json('data.0.location'));
        $this->assertSame('Choc arrière', $response->json('data.0.description'));
        $this->assertSame('Auto · Wafa Assurance · Dossier #72', $response->json('data.0.contract_label'));

        $items = collect($response->json('data'))->keyBy('reference');
        $this->assertSame('waiting', $items['SIN-FR-2']['status_category']);
        $this->assertSame('closed', $items['SIN-FR-3']['status_category']);
    }

    public function test_declaration_is_written_to_the_linked_crm_with_secure_attachments(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client France',
            'prenom' => 'Camille',
        ]);
        DB::connection('crm_france')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
            ['id' => 11, 'name' => 'Accompagnement en cas de sinistre'],
        ]);
        DB::connection('crm_france')->table('reclamation_statuses')->insert([
            ['id' => 1, 'name' => 'Nouvelle'],
            ['id' => 2, 'name' => 'En attente'],
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            'id' => 72,
            'client_id' => 18,
            'form_id' => 1,
            'status_id' => 1,
        ]);
        DB::connection('crm_france')->table('fields')->insert([
            ['id' => 1, 'name' => 'partenaire', 'type' => 'text', 'form_id' => 1, 'required' => false],
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            'lead_id' => 72,
            'field_id' => 1,
            'value' => 'AXA',
            'received' => true,
            'received_at' => now(),
        ]);

        $incidentDate = now()->subDay()->toDateString();
        $response = $this->actingAs($customer, 'sanctum')
            ->post('/api/claims', [
                'contract_id' => 72,
                'claim_type_id' => 10,
                'incident_date' => $incidentDate,
                'location' => 'Lyon',
                'description' => 'Collision avec un pilier dans le parking.',
                'attachments' => [
                    UploadedFile::fake()->create('constat.pdf', 50, 'application/pdf'),
                    UploadedFile::fake()->create('photo.jpg', 100, 'image/jpeg'),
                ],
            ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('message', 'Votre déclaration de sinistre a été transmise à votre conseiller.')
            ->assertJsonPath('data.claim_type', 'Sinistres')
            ->assertJsonPath('data.contract_id', 72)
            ->assertJsonPath('data.status', 'Nouvelle')
            ->assertJsonPath('data.status_category', 'progress')
            ->assertJsonPath('data.incident_date', $incidentDate)
            ->assertJsonPath('data.location', 'Lyon')
            ->assertJsonPath('data.description', 'Collision avec un pilier dans le parking.')
            ->assertJsonPath('data.attachments_count', 2)
            ->assertJsonPath('data.attachments.0.name', 'constat')
            ->assertJsonPath('data.attachments.1.name', 'photo');

        $reference = $response->json('data.reference');
        $this->assertStringStartsWith('SIN-', $reference);
        $this->assertStringContainsString('-', $reference);

        $reclamation = DB::connection('crm_france')->table('reclamations')->first();
        $this->assertNotNull($reclamation);
        $this->assertSame(72, (int) $reclamation->lead_id);
        $this->assertSame(10, (int) $reclamation->type_id);
        $this->assertSame(1, (int) $reclamation->status_id);
        $this->assertSame('email', $reclamation->source);
        $this->assertSame($reference, $reclamation->refrence_dossier);
        $this->assertSame('Camille Client France', $reclamation->name);
        $this->assertSame('AXA', $reclamation->partenaire);
        $this->assertSame('niveau_0', $reclamation->niveau);
        $this->assertNotNull($reclamation->treat_before);
        $this->assertStringContainsString('Date du sinistre : '.$incidentDate, $reclamation->description);
        $this->assertStringContainsString('Lieu du sinistre : Lyon', $reclamation->description);
        $this->assertStringContainsString('Collision avec un pilier', $reclamation->description);

        $fields = DB::connection('crm_france')->table('fields')
            ->where('name', 'like', 'sinistre_'.$reclamation->id.'_%')
            ->orderBy('id')
            ->get();
        $this->assertCount(2, $fields);
        $this->assertSame('sinistre_'.$reclamation->id.'_1', $fields[0]->name);
        $this->assertSame('constat', $fields[0]->label);
        $this->assertSame('file', $fields[0]->type);
        $this->assertSame('sinistre_'.$reclamation->id.'_2', $fields[1]->name);
        $this->assertSame('photo', $fields[1]->label);

        $pivots = DB::connection('crm_france')->table('field_lead')
            ->where('lead_id', 72)
            ->whereIn('field_id', $fields->pluck('id')->all())
            ->orderBy('id')
            ->get();
        $this->assertCount(2, $pivots);
        foreach ($pivots as $pivot) {
            $this->assertStringStartsWith('/storage/documents/auto/sinistres/', $pivot->value);
            $this->assertTrue((bool) $pivot->received);
            $this->assertNotNull($pivot->received_at);
            Storage::disk('crm_documents_france')->assertExists(
                substr($pivot->value, strlen('/storage/')),
            );
        }

        $this->assertDatabaseCount('reclamations', 0, 'crm_maroc');
        $this->assertDatabaseCount('fields', 0, 'crm_maroc');
        $this->assertDatabaseCount('field_lead', 0, 'crm_maroc');
        $this->assertSame([], Storage::disk('crm_documents_maroc')->allFiles());

        $viewUrl = $response->json('data.attachments.0.view_url');
        $this->assertNotNull($viewUrl);
        $this->assertStringContainsString('signature=', $viewUrl);
        $this->get($viewUrl)
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/claims')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.reference', $reference)
            ->assertJsonPath('data.0.attachments_count', 2);
    }

    public function test_declaration_rejects_invalid_payload_foreign_or_inactive_contracts(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            ['id' => 18, 'name' => 'Client France'],
            ['id' => 19, 'name' => 'Autre Client'],
        ]);
        DB::connection('crm_france')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
        ]);
        DB::connection('crm_france')->table('reclamation_statuses')->insert([
            ['id' => 1, 'name' => 'Nouvelle'],
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
            ['id' => 73, 'client_id' => 18, 'form_id' => 1, 'status_id' => 46],
            ['id' => 80, 'client_id' => 19, 'form_id' => 1, 'status_id' => 1],
        ]);

        $payload = [
            'contract_id' => 72,
            'claim_type_id' => 10,
            'incident_date' => now()->subDay()->toDateString(),
            'location' => 'Paris',
            'description' => 'Description valide du sinistre.',
        ];

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'contract_id',
                'claim_type_id',
                'incident_date',
                'location',
                'description',
            ]);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [
                ...$payload,
                'incident_date' => now()->addDay()->toDateString(),
                'claim_type_id' => 999,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['incident_date']);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [...$payload, 'contract_id' => 80])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Contrat introuvable ou inactif.');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [...$payload, 'contract_id' => 73])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Contrat introuvable ou inactif.');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/claims', [...$payload, 'claim_type_id' => 999])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Type de sinistre invalide.');

        $this->assertDatabaseCount('reclamations', 0, 'crm_france');
        $this->assertDatabaseCount('fields', 0, 'crm_france');
        $this->assertDatabaseCount('field_lead', 0, 'crm_france');
        $this->assertSame([], Storage::disk('crm_documents_france')->allFiles());
    }

    public function test_declaration_rejects_invalid_attachments_without_writing_anything(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client France',
        ]);
        DB::connection('crm_france')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
        ]);
        DB::connection('crm_france')->table('reclamation_statuses')->insert([
            ['id' => 1, 'name' => 'Nouvelle'],
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
        ]);

        $payload = [
            'contract_id' => 72,
            'claim_type_id' => 10,
            'incident_date' => now()->subDay()->toDateString(),
            'location' => 'Paris',
            'description' => 'Description valide du sinistre.',
        ];

        $this->actingAs($customer, 'sanctum')
            ->post('/api/claims', [
                ...$payload,
                'attachments' => [
                    UploadedFile::fake()->create('piece.txt', 10, 'text/plain'),
                ],
            ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['attachments.0']);

        $this->actingAs($customer, 'sanctum')
            ->post('/api/claims', [
                ...$payload,
                'attachments' => [
                    UploadedFile::fake()->create('trop-lourd.pdf', 10241, 'application/pdf'),
                ],
            ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['attachments.0']);

        $this->assertDatabaseCount('reclamations', 0, 'crm_france');
        $this->assertDatabaseCount('fields', 0, 'crm_france');
        $this->assertDatabaseCount('field_lead', 0, 'crm_france');
        $this->assertSame([], Storage::disk('crm_documents_france')->allFiles());
    }

    public function test_crm_failure_is_reported_as_unavailable_instead_of_an_empty_list(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client Maroc',
        ]);
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            ['id' => 91, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
        ]);
        DB::connection('crm_maroc')->table('types')->insert([
            ['id' => 10, 'name' => 'Sinistres'],
        ]);
        Schema::connection('crm_maroc')->drop('reclamations');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/claims')
            ->assertStatus(503)
            ->assertJsonPath('message', 'Les sinistres CRM sont temporairement indisponibles.');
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
