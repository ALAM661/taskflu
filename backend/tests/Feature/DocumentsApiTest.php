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

class DocumentsApiTest extends TestCase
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
                $table->unsignedBigInteger('user_id')->nullable();
                $table->timestamps();
                $table->softDeletes();
            });

            Schema::connection($connection)->create('forms', function (Blueprint $table): void {
                $table->id();
                $table->string('name');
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

            Schema::connection($connection)->create('leads', function (Blueprint $table): void {
                $table->id();
                $table->unsignedBigInteger('client_id')->nullable();
                $table->unsignedBigInteger('form_id')->nullable();
                $table->unsignedBigInteger('status_id')->nullable();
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
        }
    }

    public function test_unlinked_user_gets_no_documents_and_cannot_upload(): void
    {
        $customer = User::factory()->create();

        $this->getJson('/api/documents')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/documents')
            ->assertOk()
            ->assertExactJson([
                'data' => [],
                'meta' => [
                    'crm_connected' => false,
                    'total' => 0,
                    'contracts' => 0,
                    'quittances' => 0,
                    'attestations' => 0,
                    'others' => 0,
                ],
            ]);

        $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Contrat',
                'document' => UploadedFile::fake()->create('contrat.pdf', 20, 'application/pdf'),
            ])
            ->assertStatus(409);
    }

    public function test_documents_are_scoped_to_the_linked_client_and_environment(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client France',
            'prenom' => 'Camille',
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
            ['id' => 73, 'client_id' => 18, 'form_id' => 1, 'status_id' => 46],
        ]);
        DB::connection('crm_france')->table('fields')->insert([
            ['id' => 5, 'name' => 'contrat', 'type' => 'file', 'label' => 'Contrat', 'form_id' => 1, 'required' => false],
            ['id' => 6, 'name' => 'attestation', 'type' => 'file', 'label' => 'Attestation', 'form_id' => 1, 'required' => false],
            ['id' => 7, 'name' => 'devis', 'type' => 'file', 'label' => 'Devis', 'form_id' => 1, 'required' => false],
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            'lead_id' => 72,
            'field_id' => 5,
            'value' => '/storage/documents/Auto/contrat/contrat.pdf',
            'received' => true,
            'received_at' => now(),
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            'lead_id' => 72,
            'field_id' => 6,
            'value' => '/storage/documents/Auto/attestation/attestation.pdf',
            'received' => true,
            'received_at' => now(),
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            'lead_id' => 73,
            'field_id' => 5,
            'value' => '/storage/documents/Auto/contrat/closed.pdf',
            'received' => true,
            'received_at' => now(),
        ]);
        Storage::disk('crm_documents_france')->put(
            'documents/Auto/contrat/contrat.pdf',
            '%PDF-1.4 contrat',
        );
        Storage::disk('crm_documents_france')->put(
            'documents/Auto/attestation/attestation.pdf',
            '%PDF-1.4 attestation',
        );

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client Maroc',
            'prenom' => 'Youssef',
        ]);
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 1, 'name' => 'Moto'],
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            ['id' => 91, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
        ]);
        DB::connection('crm_maroc')->table('fields')->insert([
            ['id' => 5, 'name' => 'contrat', 'type' => 'file', 'label' => 'Contrat Maroc', 'form_id' => 1, 'required' => false],
        ]);
        DB::connection('crm_maroc')->table('field_lead')->insert([
            'lead_id' => 91,
            'field_id' => 5,
            'value' => '/storage/documents/Moto/contrat/maroc.pdf',
            'received' => true,
            'received_at' => now(),
        ]);
        Storage::disk('crm_documents_maroc')->put(
            'documents/Moto/contrat/maroc.pdf',
            '%PDF-1.4 maroc',
        );

        $response = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/documents')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.total', 2)
            ->assertJsonPath('meta.contracts', 1)
            ->assertJsonPath('meta.attestations', 1)
            ->assertJsonMissing(['name' => 'Contrat Maroc'])
            ->assertJsonMissing(['reference' => 'CRM-91-5']);

        $items = collect($response->json('data'))->keyBy('reference');
        $this->assertTrue($items->has('CRM-72-5'));
        $this->assertTrue($items->has('CRM-72-6'));
        $this->assertSame('Contrat', $items['CRM-72-5']['type']);
        $this->assertSame('Attestation', $items['CRM-72-6']['type']);
        $this->assertSame(72, $items['CRM-72-5']['lead_id']);
        $this->assertSame(5, $items['CRM-72-5']['field_id']);
        $this->assertTrue($items['CRM-72-5']['download_available']);
        $this->assertNotEmpty($items['CRM-72-5']['view_url']);
        $this->assertNotSame('—', $items['CRM-72-5']['size']);
    }

    public function test_download_and_signed_view_require_the_owning_link(): void
    {
        $franceCustomer = User::factory()->create();
        $otherCustomer = User::factory()->create();
        $this->link($franceCustomer, '18', 'france');
        $this->link($otherCustomer, '19', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            ['id' => 18, 'name' => 'Client France'],
            ['id' => 19, 'name' => 'Autre Client'],
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1],
            ['id' => 80, 'client_id' => 19, 'form_id' => 1, 'status_id' => 1],
        ]);
        DB::connection('crm_france')->table('fields')->insert([
            ['id' => 5, 'name' => 'contrat', 'type' => 'file', 'label' => 'Contrat', 'form_id' => 1, 'required' => false],
            ['id' => 6, 'name' => 'contrat', 'type' => 'file', 'label' => 'Contrat', 'form_id' => 1, 'required' => false],
        ]);
        DB::connection('crm_france')->table('field_lead')->insert([
            [
                'lead_id' => 72,
                'field_id' => 5,
                'value' => '/storage/documents/Auto/contrat/owned.pdf',
                'received' => true,
                'received_at' => now(),
            ],
            [
                'lead_id' => 80,
                'field_id' => 6,
                'value' => '/storage/documents/Auto/contrat/other.pdf',
                'received' => true,
                'received_at' => now(),
            ],
        ]);
        Storage::disk('crm_documents_france')->put(
            'documents/Auto/contrat/owned.pdf',
            '%PDF-1.4 owned',
        );
        Storage::disk('crm_documents_france')->put(
            'documents/Auto/contrat/other.pdf',
            '%PDF-1.4 other',
        );

        $this->getJson('/api/documents/72/5/download')->assertUnauthorized();

        $this->actingAs($franceCustomer, 'sanctum')
            ->get('/api/documents/72/5/download')
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf')
            ->assertDownload('owned.pdf');

        $this->actingAs($franceCustomer, 'sanctum')
            ->getJson('/api/documents/80/6/download')
            ->assertNotFound();

        $this->actingAs($franceCustomer, 'sanctum')
            ->getJson('/api/documents/72/6/download')
            ->assertNotFound();

        $this->actingAs($otherCustomer, 'sanctum')
            ->get('/api/documents/80/6/download')
            ->assertOk()
            ->assertDownload('other.pdf');

        $viewUrl = $this->actingAs($franceCustomer, 'sanctum')
            ->getJson('/api/documents')
            ->assertOk()
            ->json('data.0.view_url');

        $this->get($viewUrl)
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf');

        $this->get($viewUrl.'tampered')
            ->assertForbidden();
    }

    public function test_upload_writes_to_the_linked_crm_storage_and_reuses_the_type_field(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client France',
            'prenom' => 'Camille',
        ]);
        DB::connection('crm_france')->table('forms')->insert([
            ['id' => 1, 'name' => 'Auto'],
        ]);
        DB::connection('crm_france')->table('leads')->insert([
            ['id' => 72, 'client_id' => 18, 'form_id' => 1, 'status_id' => 1, 'updated_at' => now(), 'created_at' => now()],
            ['id' => 73, 'client_id' => 18, 'form_id' => 1, 'status_id' => 46, 'updated_at' => now(), 'created_at' => now()],
        ]);
        DB::connection('crm_france')->table('fields')->insert([
            ['id' => 9, 'name' => 'autre', 'type' => 'file', 'label' => 'Autre', 'form_id' => 1, 'required' => false],
        ]);

        $first = $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Contrat',
                'document' => UploadedFile::fake()->create('mon contrat.pdf', 120, 'application/pdf'),
            ])
            ->assertCreated()
            ->assertJsonPath('message', 'Votre document a été déposé avec succès.')
            ->assertJsonPath('data.name', 'Contrat')
            ->assertJsonPath('data.type', 'Contrat')
            ->assertJsonPath('data.lead_id', 72);

        $this->assertSame('CRM-72-', substr($first->json('data.reference'), 0, 7));

        $field = DB::connection('crm_france')->table('fields')
            ->where('form_id', 1)
            ->where('name', 'contrat')
            ->first();
        $this->assertNotNull($field);
        $this->assertSame('file', $field->type);
        $this->assertSame('Contrat', $field->label);

        $pivot = DB::connection('crm_france')->table('field_lead')
            ->where('lead_id', 72)
            ->where('field_id', $field->id)
            ->first();
        $this->assertNotNull($pivot);
        $this->assertStringStartsWith('/storage/documents/auto/contrat/', $pivot->value);
        $this->assertTrue((bool) $pivot->received);
        $this->assertNotNull($pivot->received_at);

        $relativePath = substr($pivot->value, strlen('/storage/'));
        Storage::disk('crm_documents_france')->assertExists($relativePath);
        Storage::disk('crm_documents_maroc')->assertMissing($relativePath);
        $this->assertDatabaseCount('fields', 0, 'crm_maroc');
        $this->assertDatabaseCount('field_lead', 0, 'crm_maroc');

        $second = $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Contrat',
                'document' => UploadedFile::fake()->create('nouveau contrat.pdf', 80, 'application/pdf'),
            ])
            ->assertCreated();

        $this->assertSame($second->json('data.field_id'), $first->json('data.field_id'));
        $this->assertSame(1, DB::connection('crm_france')->table('fields')
            ->where('form_id', 1)
            ->where('name', 'contrat')
            ->count());
        $this->assertSame(1, DB::connection('crm_france')->table('field_lead')
            ->where('lead_id', 72)
            ->where('field_id', $field->id)
            ->count());

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/documents')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.name', 'Contrat')
            ->assertJsonPath('data.0.type', 'Contrat')
            ->assertJsonPath('data.0.id', '72:'.$field->id);
    }

    public function test_upload_validates_payload_and_requires_an_active_crm_lead(): void
    {
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Client Maroc',
        ]);
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 1, 'name' => 'Moto'],
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            ['id' => 91, 'client_id' => 18, 'form_id' => 1, 'status_id' => 46],
        ]);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/documents', ['type' => 'Facture'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['type', 'document']);

        $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Autre',
                'document' => UploadedFile::fake()->create('notes.txt', 5, 'text/plain'),
            ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['document']);

        $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Autre',
                'document' => UploadedFile::fake()->create('trop-lourd.pdf', 10241, 'application/pdf'),
            ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['document']);

        $this->actingAs($customer, 'sanctum')
            ->post('/api/documents', [
                'type' => 'Autre',
                'document' => UploadedFile::fake()->create('valide.pdf', 20, 'application/pdf'),
            ], ['Accept' => 'application/json'])
            ->assertStatus(409)
            ->assertJsonPath('message', 'Aucun dossier CRM actif n’est associé à ce client.');

        $this->assertDatabaseCount('fields', 0, 'crm_maroc');
        $this->assertDatabaseCount('field_lead', 0, 'crm_maroc');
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
