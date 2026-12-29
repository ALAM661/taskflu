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

class QuotesApiTest extends TestCase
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

        Schema::connection('crm_auth')->create('users', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->string('email')->nullable();
            $table->string('phone')->nullable();
            $table->boolean('is_active')->default(true);
            $table->softDeletes();
            $table->timestamps();
        });

        foreach (['crm_maroc', 'crm_france'] as $connection) {
            $this->createCrmSchema($connection);
        }
    }

    private function createCrmSchema(string $connection): void
    {
        Schema::connection($connection)->create('clients', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->string('prenom')->nullable();
            $table->string('email')->nullable();
            $table->string('phone')->nullable();
            $table->string('civilite')->nullable();
            $table->date('date_naissance')->nullable();
            $table->string('lieu_naissance')->nullable();
            $table->string('profession')->nullable();
            $table->string('adresse_postale')->nullable();
            $table->text('address')->nullable();
            $table->string('zipcode')->nullable();
            $table->unsignedBigInteger('user_id')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::connection($connection)->create('forms', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->timestamps();
        });

        Schema::connection($connection)->create('sections', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->unsignedBigInteger('form_id');
            $table->integer('order')->default(0);
            $table->timestamps();
        });

        Schema::connection($connection)->create('ddc_fields', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->string('type')->default('text');
            $table->string('value')->nullable();
            $table->boolean('required')->default(false);
            $table->unsignedBigInteger('section_id');
            $table->integer('order')->nullable();
            $table->string('fieldid')->nullable();
            $table->string('label')->nullable();
            $table->timestamps();
        });

        Schema::connection($connection)->create('options', function (Blueprint $table): void {
            $table->id();
            $table->string('value');
            $table->unsignedBigInteger('ddc_field_id');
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

        Schema::connection($connection)->create('statuses', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->unsignedBigInteger('step_id')->nullable();
        });

        Schema::connection($connection)->create('leads', function (Blueprint $table): void {
            $table->id();
            $table->unsignedBigInteger('status_id')->nullable();
            $table->string('source');
            $table->timestamps();
            $table->timestamp('handled_at')->nullable();
            $table->string('track_status')->default('pending');
            $table->bigInteger('time_to_handle')->nullable();
            $table->unsignedBigInteger('form_id');
            $table->unsignedBigInteger('created_by')->nullable();
            $table->unsignedBigInteger('agent_id')->nullable();
            $table->unsignedBigInteger('manager_id')->nullable();
            $table->text('autre')->nullable();
            $table->unsignedBigInteger('client_id')->nullable();
            $table->boolean('payment_status')->default(false);
            $table->decimal('montant_encaisse', 8, 2)->default(0);
            $table->text('search_index')->nullable();
        });

        Schema::connection($connection)->create('lead_step', function (Blueprint $table): void {
            $table->id();
            $table->unsignedBigInteger('lead_id');
            $table->unsignedBigInteger('step_id');
            $table->timestamps();
        });

        Schema::connection($connection)->create('ddcs', function (Blueprint $table): void {
            $table->id();
            $table->unsignedBigInteger('created_by');
            $table->unsignedBigInteger('lead_id');
            $table->string('version')->nullable();
            $table->string('yousign_id')->nullable();
            $table->string('status')->nullable();
            $table->string('reference')->nullable();
            $table->timestamps();
        });

        Schema::connection($connection)->create('ddc_ddc_fields', function (Blueprint $table): void {
            $table->id();
            $table->unsignedBigInteger('ddc_id');
            $table->unsignedBigInteger('ddc_field_id');
            $table->text('value');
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

    private function link(User $user, string $clientId, string $environment): PaymentCustomerLink
    {
        return PaymentCustomerLink::query()->create([
            'user_id' => $user->getKey(),
            'crm_customer_reference' => $clientId,
            'crm_environment' => $environment,
            'source' => 'crm',
        ]);
    }

    private function seedMorocco(bool $activeAdvisor = true): void
    {
        DB::connection('crm_auth')->table('users')->insert([
            'id' => 77,
            'name' => 'Conseiller Test',
            'email' => 'conseiller@example.test',
            'is_active' => $activeAdvisor,
        ]);

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 18,
            'name' => 'Alami',
            'prenom' => 'Youssef',
            'email' => 'youssef@example.test',
            'phone' => '0600000000',
            'civilite' => 'Monsieur',
            'date_naissance' => '1990-05-12',
            'adresse_postale' => '12 rue des Fleurs',
            'zipcode' => '20000',
            'user_id' => 77,
        ]);
        DB::connection('crm_maroc')->table('statuses')->insert([
            ['id' => 46, 'name' => 'Nouveau', 'step_id' => 2],
            ['id' => 76, 'name' => 'En cours', 'step_id' => 2],
            ['id' => 121, 'name' => 'Devis envoyé', 'step_id' => 3],
            ['id' => 91, 'name' => 'Devis signé', 'step_id' => 4],
            ['id' => 85, 'name' => 'Perdu (Inassurable)', 'step_id' => 3],
        ]);
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 58, 'name' => 'AUTO'],
            ['id' => 112, 'name' => 'multirisque-professionnelle'],
            ['id' => 188, 'name' => 'Voyage'],
            ['id' => 66, 'name' => '-'],
        ]);
        DB::connection('crm_maroc')->table('sections')->insert([
            ['id' => 54, 'name' => 'Souscripteur', 'form_id' => 58, 'order' => 1],
            ['id' => 60, 'name' => 'Produit Assurance', 'form_id' => 58, 'order' => 7],
            ['id' => 61, 'name' => 'CB1', 'form_id' => 58, 'order' => 8],
        ]);
        DB::connection('crm_maroc')->table('ddc_fields')->insert([
            ['id' => 192, 'name' => 'civilite', 'type' => 'select', 'required' => false, 'section_id' => 54, 'order' => 1, 'label' => 'Civilité'],
            ['id' => 193, 'name' => 'nom', 'type' => 'text', 'required' => true, 'section_id' => 54, 'order' => 2, 'label' => 'Nom'],
            ['id' => 194, 'name' => 'prenom', 'type' => 'text', 'required' => true, 'section_id' => 54, 'order' => 3, 'label' => 'Prénom'],
            ['id' => 195, 'name' => 'email', 'type' => 'email', 'required' => true, 'section_id' => 54, 'order' => 4, 'label' => 'Email'],
            ['id' => 196, 'name' => 'telephone', 'type' => 'text', 'required' => true, 'section_id' => 54, 'order' => 5, 'label' => 'Téléphone'],
            ['id' => 197, 'name' => 'datenaissance', 'type' => 'date', 'required' => false, 'section_id' => 54, 'order' => 6, 'label' => 'Date de naissance'],
            ['id' => 198, 'name' => 'prime_interne', 'type' => 'text', 'required' => false, 'section_id' => 60, 'order' => 1, 'label' => 'Prime interne'],
        ]);
        DB::connection('crm_maroc')->table('options')->insert([
            ['id' => 1, 'value' => 'Monsieur', 'ddc_field_id' => 192],
            ['id' => 2, 'value' => 'Madame', 'ddc_field_id' => 192],
        ]);
        DB::connection('crm_maroc')->table('fields')->insert([
            ['id' => 2, 'name' => 'releve_information', 'type' => 'file', 'required' => false, 'form_id' => 58, 'label' => 'Relevé d’information', 'fieldid' => 'releve_information'],
            ['id' => 3, 'name' => 'carte_grise', 'type' => 'file', 'required' => false, 'form_id' => 58, 'label' => 'Carte grise', 'fieldid' => 'carte_grise'],
            ['id' => 4, 'name' => 'cb2_etat', 'type' => 'text', 'required' => false, 'form_id' => 58, 'label' => 'cb2_etat', 'fieldid' => 'cb2_etat'],
        ]);
    }

    public function test_unlinked_user_is_provisioned_in_default_crm_and_can_request_a_quote(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create([
            'name' => 'Youssef Alami',
            'email' => 'nouveau@example.test',
            'phone' => '0611223344',
        ]);

        $this->getJson('/api/quotes')->assertUnauthorized();

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', false)
            ->assertJsonPath('meta.total', 0)
            ->assertJsonPath('data', []);

        $this->assertNull(
            DB::connection('crm_maroc')->table('clients')->where('email', 'nouveau@example.test')->first(),
        );
        $this->assertSame(0, PaymentCustomerLink::query()->count());

        $catalog = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/catalog')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.environment', 'maroc');

        $products = collect($catalog->json('data.products'))->keyBy('key');
        $this->assertTrue($products['auto']['available']);

        $link = PaymentCustomerLink::query()->where('user_id', $customer->getKey())->first();
        $this->assertNotNull($link);
        $this->assertSame('carrez_connect', $link->source);
        $this->assertSame('maroc', $link->crm_environment);
        $client = DB::connection('crm_maroc')->table('clients')
            ->where('id', $link->crm_customer_reference)
            ->first();
        $this->assertNotNull($client);
        $this->assertSame('Alami', $client->name);
        $this->assertSame('Youssef', $client->prenom);
        $this->assertSame('nouveau@example.test', $client->email);
        $this->assertSame('0611223344', $client->phone);
        $this->assertSame(0, DB::connection('crm_france')->table('clients')->count());

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/auto')
            ->assertOk()
            ->assertJsonPath('data.form.id', 58)
            ->assertJsonPath('data.identity.full_name', 'Youssef Alami');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'nouveau@example.test',
                    'ddc:196' => '0611223344',
                ],
            ])
            ->assertCreated()
            ->assertJsonPath('data.product', 'Assurance Auto');

        $lead = DB::connection('crm_maroc')->table('leads')->first();
        $this->assertNotNull($lead);
        $this->assertSame((int) $client->id, (int) $lead->client_id);

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.total', 1);
    }

    public function test_all_quote_cards_resolve_to_their_crm_forms(): void
    {
        $this->seedMorocco();
        DB::connection('crm_maroc')->table('forms')->insert([
            ['id' => 59, 'name' => 'MRH'],
            ['id' => 60, 'name' => 'Sante'],
            ['id' => 61, 'name' => 'MOTO'],
            ['id' => 62, 'name' => 'Flotte'],
        ]);
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $expected = [
            'auto' => 58,
            'habitation' => 59,
            'sante' => 60,
            'moto' => 61,
            'professionnelle' => 112,
            'flotte' => 62,
        ];

        foreach ($expected as $product => $formId) {
            $this->actingAs($customer, 'sanctum')
                ->getJson('/api/quotes/forms/'.$product)
                ->assertOk()
                ->assertJsonPath('data.product.key', $product)
                ->assertJsonPath('data.form.id', $formId);
        }

        $catalog = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/catalog')
            ->assertOk();
        $products = collect($catalog->json('data.products'))->keyBy('key');
        foreach ($expected as $product => $formId) {
            $this->assertTrue($products[$product]['available']);
            $this->assertSame($formId, $products[$product]['form_id']);
        }
    }

    public function test_catalog_and_form_are_scoped_to_environment_and_prefill_client_identity(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $catalog = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/catalog')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.environment', 'maroc');

        $products = collect($catalog->json('data.products'))->keyBy('key');
        $this->assertTrue($products['auto']['available']);
        $this->assertSame(58, $products['auto']['form_id']);
        $this->assertFalse($products['prevoyance']['available']);
        $this->assertTrue($products['autres']['available']);
        $this->assertSame(['Voyage'], array_column($products['autres']['options'], 'label'));

        $form = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/auto')
            ->assertOk()
            ->assertJsonPath('data.product.key', 'auto')
            ->assertJsonPath('data.form.id', 58)
            ->assertJsonPath('data.identity.full_name', 'Youssef Alami')
            ->assertJsonPath('data.sections.0.name', 'Souscripteur')
            ->assertJsonPath('data.sections.0.fields.0.name', 'civilite')
            ->assertJsonPath('data.sections.0.fields.0.options.0', 'Monsieur')
            ->assertJsonPath('data.sections.0.fields.1.value', 'Alami')
            ->assertJsonPath('data.sections.0.fields.2.value', 'Youssef')
            ->assertJsonPath('data.sections.0.fields.3.value', 'youssef@example.test')
            ->assertJsonPath('data.sections.0.fields.4.value', '0600000000')
            ->assertJsonPath('data.sections.0.fields.5.value', '1990-05-12')
            ->assertJsonPath('data.documents.0.label', 'Relevé d’information');

        $this->assertCount(1, $form->json('data.sections'));
        $this->assertSame(['civilite', 'nom', 'prenom', 'email', 'telephone', 'datenaissance'], array_column($form->json('data.sections.0.fields'), 'name'));

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/prevoyance')
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Ce produit d’assurance n’est pas encore disponible dans votre espace.');
    }

    public function test_other_assurance_requires_an_allowed_form(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/autres')
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Sélectionnez un type d’assurance.');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/autres?form_id=66')
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Formulaire d’assurance invalide.');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/autres?form_id=188')
            ->assertOk()
            ->assertJsonPath('data.form.id', 188)
            ->assertJsonPath('data.product.label', 'Autres assurances');
    }

    public function test_quote_request_writes_lead_ddc_fields_and_attachment_to_the_linked_crm_and_lists_it(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $fields = [
            'ddc:192' => 'Monsieur',
            'ddc:193' => 'Alami',
            'ddc:194' => 'Youssef',
            'ddc:195' => 'youssef@example.test',
            'ddc:196' => '0600000000',
            'ddc:197' => '1990-05-12',
        ];

        $response = $this->actingAs($customer, 'sanctum')
            ->post('/api/quotes', [
                'product' => 'auto',
                'fields' => json_encode($fields),
                'files' => [2 => UploadedFile::fake()->create('releve.pdf', 50, 'application/pdf')],
            ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('message', 'Votre demande de devis a été transmise à votre conseiller.')
            ->assertJsonPath('data.product', 'Assurance Auto')
            ->assertJsonPath('data.product_key', 'auto')
            ->assertJsonPath('data.status', 'Nouveau')
            ->assertJsonPath('data.status_category', 'new');

        $reference = $response->json('data.reference');
        $this->assertStringStartsWith('DEV-', $reference);

        $lead = DB::connection('crm_maroc')->table('leads')->first();
        $this->assertNotNull($lead);
        $this->assertSame('Carrez Connect', $lead->source);
        $this->assertSame('handled', $lead->track_status);
        $this->assertSame(46, (int) $lead->status_id);
        $this->assertSame(58, (int) $lead->form_id);
        $this->assertSame(18, (int) $lead->client_id);
        $this->assertSame(77, (int) $lead->agent_id);
        $this->assertSame(77, (int) $lead->created_by);
        $this->assertStringContainsString('Produit: Assurance Auto', $lead->autre);
        $this->assertStringContainsString('Empreinte: ', $lead->autre);
        $this->assertStringContainsString('youssef', $lead->search_index);

        $this->assertSame(1, DB::connection('crm_maroc')->table('lead_step')->where('lead_id', $lead->id)->where('step_id', 2)->count());

        $ddc = DB::connection('crm_maroc')->table('ddcs')->where('lead_id', $lead->id)->first();
        $this->assertNotNull($ddc);
        $this->assertSame($reference, $ddc->reference);
        $this->assertSame(77, (int) $ddc->created_by);

        $pivot = DB::connection('crm_maroc')->table('ddc_ddc_fields')
            ->where('ddc_id', $ddc->id)
            ->orderBy('ddc_field_id')
            ->get()
            ->keyBy('ddc_field_id');
        $this->assertCount(6, $pivot);
        $this->assertSame('Alami', $pivot[193]->value);
        $this->assertSame('Youssef', $pivot[194]->value);

        $leadFields = DB::connection('crm_maroc')->table('field_lead')
            ->where('lead_id', $lead->id)
            ->orderBy('field_id')
            ->get()
            ->keyBy('field_id');
        $this->assertCount(3, $leadFields);
        $this->assertStringStartsWith('/storage/documents/auto/devis/', $leadFields[2]->value);
        $this->assertTrue((bool) $leadFields[2]->received);
        $this->assertNotNull($leadFields[2]->received_at);
        $this->assertSame('', $leadFields[3]->value);
        $this->assertSame('', $leadFields[4]->value);
        Storage::disk('crm_documents_maroc')->assertExists(
            substr($leadFields[2]->value, strlen('/storage/')),
        );
        $this->assertSame([], Storage::disk('crm_documents_france')->allFiles());

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes')
            ->assertOk()
            ->assertJsonPath('meta.crm_connected', true)
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('meta.new', 1)
            ->assertJsonPath('data.0.reference', $reference)
            ->assertJsonPath('data.0.product', 'Assurance Auto')
            ->assertJsonPath('data.0.status', 'Nouveau');
    }

    public function test_duplicate_request_is_rejected_within_the_window(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $payload = [
            'product' => 'auto',
            'fields' => json_encode([
                'ddc:193' => 'Alami',
                'ddc:194' => 'Youssef',
                'ddc:195' => 'youssef@example.test',
                'ddc:196' => '0600000000',
            ]),
        ];

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', $payload)
            ->assertCreated();

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', $payload)
            ->assertStatus(409)
            ->assertJsonPath('message', 'Une demande de devis identique vient déjà d’être envoyée. Consultez vos devis pour suivre son traitement.');

        $this->assertSame(1, DB::connection('crm_maroc')->table('leads')->count());
    }

    public function test_validation_rejects_invalid_fields_files_and_unknown_ids_without_writing(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => ['ddc:193' => ''],
            ])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Le champ « Nom » est obligatoire.');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'pas-un-email',
                    'ddc:196' => '0600000000',
                ],
            ])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Le champ « Email » doit contenir une adresse e-mail valide.');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                    'ddc:198' => 'Interdit',
                ],
            ])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Un champ du formulaire est invalide.');

        $this->actingAs($customer, 'sanctum')
            ->post('/api/quotes', [
                'product' => 'auto',
                'fields' => json_encode([
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                ]),
                'files' => [2 => UploadedFile::fake()->create('piece.txt', 10, 'text/plain')],
            ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['files.2']);

        $this->assertSame(0, DB::connection('crm_maroc')->table('leads')->count());
        $this->assertSame(0, DB::connection('crm_maroc')->table('ddcs')->count());
        $this->assertSame([], Storage::disk('crm_documents_maroc')->allFiles());
    }

    public function test_quotes_are_isolated_between_clients_and_environments_and_unknown_products_are_isolated(): void
    {
        $this->seedMorocco();
        $customer = User::factory()->create();
        $this->link($customer, '18', 'maroc');

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                ],
            ])
            ->assertCreated();

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 19,
            'name' => 'Autre',
            'prenom' => 'Client',
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            'id' => 500,
            'status_id' => 46,
            'source' => 'Carrez Connect',
            'form_id' => 58,
            'client_id' => 19,
            'autre' => '[Carrez Connect] Produit: Assurance Auto',
            'track_status' => 'handled',
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            'id' => 501,
            'status_id' => 46,
            'source' => 'APPEL',
            'form_id' => 58,
            'client_id' => 18,
            'autre' => 'Lead téléphonique',
            'track_status' => 'handled',
        ]);

        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'France',
            'prenom' => 'Camille',
        ]);
        DB::connection('crm_france')->table('forms')->insert(['id' => 58, 'name' => 'AUTO']);
        DB::connection('crm_france')->table('leads')->insert([
            'id' => 700,
            'status_id' => 46,
            'source' => 'Carrez Connect',
            'form_id' => 58,
            'client_id' => 18,
            'autre' => '[Carrez Connect] Produit: Assurance Auto',
            'track_status' => 'handled',
        ]);

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonMissing(['id' => 500])
            ->assertJsonMissing(['id' => 501])
            ->assertJsonMissing(['id' => 700]);
    }

    public function test_quote_pdf_is_generated_for_the_owner_with_real_crm_data_and_is_downloadable(): void
    {
        $this->seedMorocco();
        DB::connection('crm_maroc')->table('sections')->insert([
            'id' => 55,
            'name' => 'Détails du véhicule',
            'form_id' => 58,
            'order' => 2,
        ]);
        DB::connection('crm_maroc')->table('ddc_fields')->insert([
            ['id' => 199, 'name' => 'formule', 'type' => 'text', 'required' => false, 'section_id' => 55, 'order' => 1, 'label' => 'Formule d’assurance souhaitée'],
            ['id' => 200, 'name' => 'date_effet', 'type' => 'date', 'required' => false, 'section_id' => 55, 'order' => 2, 'label' => 'Date d’effet souhaitée'],
            ['id' => 201, 'name' => 'compagnie_actuelle', 'type' => 'text', 'required' => false, 'section_id' => 55, 'order' => 3, 'label' => 'Compagnie d’assurance'],
        ]);
        config([
            'crm.broker.address' => '10 avenue des Assurances, Casablanca',
            'crm.broker.phone' => '+212 522 000 000',
            'crm.broker.email' => 'contact@example.test',
        ]);
        $customer = User::factory()->create();
        $link = $this->link($customer, '18', 'maroc');

        $response = $this->actingAs($customer, 'sanctum')
            ->post('/api/quotes', [
                'product' => 'auto',
                'fields' => json_encode([
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                    'ddc:199' => 'Tous risques',
                    'ddc:200' => '2027-03-01',
                    'ddc:201' => 'AXA',
                ]),
                'files' => [2 => UploadedFile::fake()->create('releve.pdf', 50, 'application/pdf')],
            ], ['Accept' => 'application/json'])
            ->assertCreated();

        $leadId = (int) $response->json('data.id');
        $reference = (string) $response->json('data.reference');
        $filename = 'Carrez-Demande-de-devis-'.$reference.'.pdf';

        $data = app(\App\Services\Crm\CrmQuoteService::class)
            ->documentData($link, $leadId, $customer);
        $this->assertNotNull($data);
        $this->assertSame('DEMANDE DE DEVIS', $data['title']);
        $this->assertFalse($data['has_proposal']);
        $this->assertSame('Tarif en attente de validation', $data['tariff']['value']);
        $this->assertSame('Youssef Alami', $data['identity']['full_name']);
        $this->assertSame('youssef@example.test', $data['identity']['email']);
        $this->assertSame('0600000000', $data['identity']['phone']);
        $this->assertSame('12 rue des Fleurs 20000', $data['identity']['address']);
        $this->assertSame('Tous risques', $data['formula']);
        $this->assertSame('01/03/2027', $data['effective_date']);
        $this->assertSame('AXA', $data['insurer']);
        $this->assertSame('Carrez Conseil Assurances', $data['broker']['name']);
        $this->assertSame('10 avenue des Assurances, Casablanca', $data['broker']['address']);
        $this->assertSame('+212 522 000 000', $data['broker']['phone']);
        $this->assertSame('contact@example.test', $data['broker']['email']);
        $this->assertSame([], $data['guarantees']);
        $this->assertSame(['Relevé d’information'], $data['attachments']);
        $this->assertSame('Détails du véhicule', $data['sections'][1]['name']);
        $this->assertContains('Tous risques', array_column($data['sections'][1]['fields'], 'value'));

        $view = $this->actingAs($customer, 'sanctum')
            ->get('/api/quotes/'.$leadId.'/pdf')
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf')
            ->assertHeader('content-disposition', 'inline; filename="'.$filename.'"');
        $this->assertStringStartsWith('%PDF', (string) $view->getContent());
        $this->assertGreaterThan(10000, strlen((string) $view->getContent()));

        $this->actingAs($customer, 'sanctum')
            ->get('/api/quotes/'.$leadId.'/pdf/download')
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf')
            ->assertHeader('content-disposition', 'attachment; filename="'.$filename.'"');
    }

    public function test_available_proposal_populates_pdf_tariff_guarantees_and_title(): void
    {
        $this->seedMorocco();
        DB::connection('crm_maroc')->table('sections')->insert([
            'id' => 55,
            'name' => 'Détails du véhicule',
            'form_id' => 58,
            'order' => 2,
        ]);
        DB::connection('crm_maroc')->table('ddc_fields')->insert([
            ['id' => 202, 'name' => 'prime', 'type' => 'text', 'required' => false, 'section_id' => 55, 'order' => 1, 'label' => 'Prime annuelle'],
            ['id' => 203, 'name' => 'garanties', 'type' => 'text', 'required' => false, 'section_id' => 55, 'order' => 2, 'label' => 'Garanties'],
        ]);
        $customer = User::factory()->create();
        $link = $this->link($customer, '18', 'maroc');

        $response = $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                    'ddc:202' => '4 500,50 MAD',
                    'ddc:203' => 'RC, Vol, Bris de glace',
                ],
            ])
            ->assertCreated();

        $leadId = (int) $response->json('data.id');
        $reference = (string) $response->json('data.reference');
        DB::connection('crm_maroc')->table('leads')
            ->where('id', $leadId)
            ->update(['status_id' => 121]);

        $data = app(\App\Services\Crm\CrmQuoteService::class)
            ->documentData($link, $leadId, $customer);
        $this->assertNotNull($data);
        $this->assertTrue($data['has_proposal']);
        $this->assertSame('DEVIS D’ASSURANCE', $data['title']);
        $this->assertSame('4 500,50 MAD', $data['tariff']['value']);
        $this->assertSame(['RC, Vol, Bris de glace'], $data['guarantees']);

        $this->actingAs($customer, 'sanctum')
            ->get('/api/quotes/'.$leadId.'/pdf')
            ->assertOk()
            ->assertHeader(
                'content-disposition',
                'inline; filename="Carrez-Devis-'.$reference.'.pdf"',
            );
    }

    public function test_quote_pdf_is_denied_for_missing_foreign_or_non_carrez_connect_quotes(): void
    {
        $this->seedMorocco();
        $owner = User::factory()->create();
        $this->link($owner, '18', 'maroc');
        $response = $this->actingAs($owner, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'auto',
                'fields' => [
                    'ddc:193' => 'Alami',
                    'ddc:194' => 'Youssef',
                    'ddc:195' => 'youssef@example.test',
                    'ddc:196' => '0600000000',
                ],
            ])
            ->assertCreated();
        $leadId = (int) $response->json('data.id');

        DB::connection('crm_maroc')->table('clients')->insert([
            'id' => 19,
            'name' => 'Autre',
            'prenom' => 'Client',
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            'id' => 500,
            'status_id' => 46,
            'source' => 'Carrez Connect',
            'form_id' => 58,
            'client_id' => 19,
            'autre' => '[Carrez Connect] Produit: Assurance Auto',
            'track_status' => 'handled',
        ]);
        DB::connection('crm_maroc')->table('leads')->insert([
            'id' => 501,
            'status_id' => 46,
            'source' => 'APPEL',
            'form_id' => 58,
            'client_id' => 18,
            'autre' => 'Lead téléphonique',
            'track_status' => 'handled',
        ]);
        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'France',
            'prenom' => 'Camille',
        ]);
        DB::connection('crm_france')->table('forms')->insert(['id' => 58, 'name' => 'AUTO']);
        DB::connection('crm_france')->table('leads')->insert([
            'id' => 700,
            'status_id' => 46,
            'source' => 'Carrez Connect',
            'form_id' => 58,
            'client_id' => 18,
            'autre' => '[Carrez Connect] Produit: Assurance Auto',
            'track_status' => 'handled',
        ]);

        $this->actingAs($owner, 'sanctum')
            ->get('/api/quotes/'.$leadId.'/pdf')
            ->assertOk();

        $other = User::factory()->create();
        $this->link($other, '19', 'maroc');
        $otherFrance = User::factory()->create();
        $this->link($otherFrance, '18', 'france');

        $this->actingAs($other, 'sanctum')
            ->getJson('/api/quotes/'.$leadId.'/pdf')
            ->assertNotFound()
            ->assertJsonPath('message', 'Devis introuvable.');
        $this->actingAs($other, 'sanctum')
            ->getJson('/api/quotes/500/pdf')
            ->assertOk();
        $this->actingAs($owner, 'sanctum')
            ->getJson('/api/quotes/500/pdf')
            ->assertNotFound();
        $this->actingAs($otherFrance, 'sanctum')
            ->getJson('/api/quotes/700/pdf')
            ->assertOk();
        $this->actingAs($owner, 'sanctum')
            ->getJson('/api/quotes/700/pdf')
            ->assertNotFound();
        $this->actingAs($owner, 'sanctum')
            ->getJson('/api/quotes/501/pdf')
            ->assertNotFound();
        $this->actingAs($owner, 'sanctum')
            ->getJson('/api/quotes/9999/pdf')
            ->assertNotFound();

        $unlinked = User::factory()->create();
        $this->actingAs($unlinked, 'sanctum')
            ->getJson('/api/quotes/'.$leadId.'/pdf')
            ->assertStatus(409);
        auth()->forgetGuards();
        $this->getJson('/api/quotes/'.$leadId.'/pdf')->assertUnauthorized();
    }

    public function test_prevoyance_is_available_in_france_and_uses_latest_status_category(): void
    {
        DB::connection('crm_auth')->table('users')->insert([
            'id' => 12,
            'name' => 'Conseiller France',
            'email' => 'fr@example.test',
            'is_active' => true,
        ]);
        DB::connection('crm_france')->table('clients')->insert([
            'id' => 18,
            'name' => 'Martin',
            'prenom' => 'Camille',
            'email' => 'camille@example.test',
            'phone' => '0611111111',
            'user_id' => 12,
        ]);
        DB::connection('crm_france')->table('statuses')->insert([
            ['id' => 46, 'name' => 'Nouveau', 'step_id' => 2],
            ['id' => 121, 'name' => 'Devis envoyé', 'step_id' => 3],
        ]);
        DB::connection('crm_france')->table('forms')->insert(['id' => 187, 'name' => 'Prévoyance']);
        DB::connection('crm_france')->table('sections')->insert([
            ['id' => 266, 'name' => 'Souscripteur', 'form_id' => 187, 'order' => 1],
            ['id' => 267, 'name' => 'Situation et antécédents', 'form_id' => 187, 'order' => 2],
        ]);
        DB::connection('crm_france')->table('ddc_fields')->insert([
            ['id' => 1001, 'name' => 'nom', 'type' => 'text', 'required' => false, 'section_id' => 266, 'order' => 1, 'label' => 'Nom'],
            ['id' => 1002, 'name' => 'prenom', 'type' => 'text', 'required' => false, 'section_id' => 266, 'order' => 2, 'label' => 'Prénom'],
            ['id' => 1003, 'name' => 'email', 'type' => 'email', 'required' => false, 'section_id' => 266, 'order' => 3, 'label' => 'Email'],
            ['id' => 1004, 'name' => 'telephone', 'type' => 'text', 'required' => false, 'section_id' => 266, 'order' => 4, 'label' => 'Téléphone'],
            ['id' => 1005, 'name' => 'situation', 'type' => 'text', 'required' => false, 'section_id' => 267, 'order' => 1, 'label' => 'Situation'],
        ]);
        $customer = User::factory()->create();
        $this->link($customer, '18', 'france');

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes/forms/prevoyance')
            ->assertOk()
            ->assertJsonPath('data.form.id', 187)
            ->assertJsonPath('data.sections.1.name', 'Situation et antécédents')
            ->assertJsonPath('data.sections.0.fields.0.value', 'Martin')
            ->assertJsonPath('data.sections.0.fields.1.value', 'Camille');

        $response = $this->actingAs($customer, 'sanctum')
            ->postJson('/api/quotes', [
                'product' => 'prevoyance',
                'fields' => [
                    'ddc:1001' => 'Martin',
                    'ddc:1002' => 'Camille',
                    'ddc:1003' => 'camille@example.test',
                    'ddc:1004' => '0611111111',
                ],
            ])
            ->assertCreated()
            ->assertJsonPath('data.product', 'Prévoyance')
            ->assertJsonPath('data.currency', 'EUR');

        $leadId = (int) $response->json('data.id');
        DB::connection('crm_france')->table('leads')
            ->where('id', $leadId)
            ->update(['status_id' => 121]);

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/quotes')
            ->assertOk()
            ->assertJsonPath('data.0.status', 'Devis envoyé')
            ->assertJsonPath('data.0.status_category', 'available')
            ->assertJsonPath('meta.available', 1);
    }
}
