<?php

namespace App\Services\Crm;

use App\Models\PaymentCustomerLink;
use Illuminate\Database\Connection;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use InvalidArgumentException;
use RuntimeException;
use Throwable;

class CrmQuoteService
{
    private const PRODUCTS = [
        'auto' => [
            'label' => 'Assurance Auto',
            'subtitle' => 'Protégez votre véhicule',
            'form_names' => ['AUTO'],
        ],
        'habitation' => [
            'label' => 'Assurance Habitation',
            'subtitle' => 'Protégez votre logement',
            'form_names' => ['MRH'],
        ],
        'sante' => [
            'label' => 'Assurance Santé',
            'subtitle' => 'Prenez soin de votre santé',
            'form_names' => ['Sante', 'Santé'],
        ],
        'moto' => [
            'label' => 'Assurance Moto',
            'subtitle' => 'Assurez votre deux-roues',
            'form_names' => ['MOTO'],
        ],
        'vtc' => [
            'label' => 'Assurance VTC',
            'subtitle' => 'Protégez votre activité',
            'form_names' => ['VTC'],
        ],
        'professionnelle' => [
            'label' => 'Assurance Professionnelle',
            'subtitle' => 'Protégez votre entreprise',
            'form_names' => ['multirisque-professionnelle', 'rc-pro'],
        ],
        'flotte' => [
            'label' => 'Assurance Flotte Automobile',
            'subtitle' => 'Assurez vos véhicules professionnels',
            'form_names' => ['Flotte', 'Flotte automobile', 'flotte-automobile', 'Flotte Auto'],
        ],
        'prevoyance' => [
            'label' => 'Prévoyance',
            'subtitle' => 'Protégez vos proches',
            'form_names' => ['Prévoyance', 'Prevoyance'],
        ],
        'autres' => [
            'label' => 'Autres assurances',
            'subtitle' => 'Découvrez nos offres',
            'form_names' => [],
        ],
    ];

    private const INTERNAL_SECTIONS = [
        'produit assurance',
        'produit',
        'cb1',
        'cb2',
        'cb3',
        'cb4',
        'cb5',
        'pret1',
        'pret2',
        'pret3',
        'pret4',
        'pret5',
        'mensualite1',
        'mensualite2',
        'mensualite3',
        'mensualite4',
        'mensualite de la premiere annee',
        'mensualite a partir de',
        '.',
    ];

    private const OPTIONAL_SECTION_PATTERNS = [
        '/^secondaire$/',
        '/^conjoint$/',
        '/^enfant[1-5]$/',
        '/^societe$/',
    ];

    private const INTERNAL_LEAD_FIELDS = [
        'cb2_etat',
        'cb3_etat',
        'comission',
        'payment',
        'frais_rajoute',
    ];

    private const IGNORED_FORMS = ['-', 'testmrh'];

    private const IDENTITY_REQUIRED = ['nom', 'prenom', 'email', 'telephone'];

    private const ATTACHMENT_EXTENSIONS = ['pdf', 'jpg', 'jpeg', 'png'];

    private const MAX_ATTACHMENTS = 20;

    private const DUPLICATE_WINDOW_MINUTES = 10;

    private const MOBILE_SOURCE = 'carrez_connect';

    public function trustedLink(?PaymentCustomerLink $link): bool
    {
        return $link !== null
            && in_array($link->source, ['crm', 'carrez_pay_manager', self::MOBILE_SOURCE], true)
            && is_string($link->crm_environment)
            && in_array($link->crm_environment, ['maroc', 'france'], true)
            && trim((string) $link->crm_customer_reference) !== '';
    }

    public function linkForUser(object $user): ?PaymentCustomerLink
    {
        return PaymentCustomerLink::query()
            ->where('user_id', $user->getKey())
            ->first();
    }

    public function ensureLinkForUser(object $user): PaymentCustomerLink
    {
        $link = $this->linkForUser($user);
        if ($link !== null) {
            if (! $this->trustedLink($link)) {
                throw new InvalidArgumentException('Votre dossier n’est pas encore relié à un client CRM.');
            }

            return $link;
        }

        return $this->provisionMobileClient($user);
    }

    private function provisionMobileClient(object $user): PaymentCustomerLink
    {
        $environment = (string) config('crm.default_environment', 'maroc');
        if (! in_array($environment, ['maroc', 'france'], true)) {
            throw new InvalidArgumentException('Environnement CRM invalide.');
        }

        $connection = config("crm.environments.$environment.connection");
        if (! is_string($connection) || $connection === '') {
            throw new InvalidArgumentException('Environnement CRM invalide.');
        }

        $database = DB::connection($connection);
        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));
        $now = now($timezone);

        $fullName = trim((string) ($user->name ?? ''));
        $parts = preg_split('/\s+/', $fullName, 2) ?: [];
        $firstName = trim((string) ($parts[0] ?? ''));
        $lastName = trim((string) ($parts[1] ?? ''));
        if ($lastName === '') {
            $lastName = $firstName !== '' ? $firstName : 'Client';
            $firstName = '';
        }

        $columns = array_flip(Schema::connection($connection)->getColumnListing('clients'));
        $attributes = [];
        $put = function (string $column, mixed $value) use (&$attributes, $columns): void {
            if (isset($columns[$column]) && $value !== null && $value !== '') {
                $attributes[$column] = $value;
            }
        };

        $put('name', $lastName);
        $put('prenom', $firstName);
        $put('email', trim((string) ($user->email ?? '')));
        $put('phone', trim((string) ($user->phone ?? '')));
        $address = trim((string) ($user->address ?? ''));
        $put('adresse_postale', $address);
        $put('address', $address);
        $put('created_at', $now);
        $put('updated_at', $now);

        $clientId = (int) $database->table('clients')->insertGetId($attributes);

        return PaymentCustomerLink::query()->create([
            'user_id' => $user->getKey(),
            'crm_customer_reference' => (string) $clientId,
            'crm_environment' => $environment,
            'source' => self::MOBILE_SOURCE,
        ]);
    }

    /** @return array<string, mixed> */
    public function catalog(PaymentCustomerLink $link): array
    {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $forms = $database->table('forms')->orderBy('name')->get(['id', 'name'])->all();

        $products = [];
        foreach (self::PRODUCTS as $key => $definition) {
            if ($key === 'autres') {
                $options = $this->extraFormsFrom($forms);
                $products[] = [
                    'key' => $key,
                    'label' => $definition['label'],
                    'subtitle' => $definition['subtitle'],
                    'available' => $options !== [],
                    'form_id' => null,
                    'form_name' => null,
                    'options' => $options,
                ];
                continue;
            }

            $form = $this->findFormForProduct($forms, $definition['form_names']);
            $products[] = [
                'key' => $key,
                'label' => $definition['label'],
                'subtitle' => $definition['subtitle'],
                'available' => $form !== null,
                'form_id' => $form ? (int) $form->id : null,
                'form_name' => $form ? (string) $form->name : null,
                'options' => [],
            ];
        }

        $clientData = $this->identityFromClient($client, null);

        return [
            'data' => [
                'products' => $products,
                'client' => $clientData,
            ],
            'meta' => [
                'crm_connected' => true,
                'environment' => $environment,
            ],
        ];
    }

    /** @return array<string, mixed> */
    public function form(
        PaymentCustomerLink $link,
        string $productKey,
        ?int $formId,
        ?object $user = null,
    ): array {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $productKey = trim($productKey);
        if (! array_key_exists($productKey, self::PRODUCTS)) {
            throw new InvalidArgumentException('Produit d’assurance invalide.');
        }

        $form = $this->resolveForm($database, $productKey, $formId);
        $definition = $this->buildDefinition(
            $database,
            $connection,
            $environment,
            $client,
            $user,
            $form,
            $productKey,
        );

        return [
            'data' => $definition,
            'meta' => [
                'crm_connected' => true,
                'environment' => $environment,
            ],
        ];
    }

    /** @return array<string, mixed> */
    public function create(
        PaymentCustomerLink $link,
        string $productKey,
        ?int $formId,
        mixed $fieldsInput,
        array $files = [],
        ?object $user = null,
    ): array {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $productKey = trim($productKey);
        if (! array_key_exists($productKey, self::PRODUCTS)) {
            throw new InvalidArgumentException('Produit d’assurance invalide.');
        }

        $form = $this->resolveForm($database, $productKey, $formId);
        $definition = $this->buildDefinition(
            $database,
            $connection,
            $environment,
            $client,
            $user,
            $form,
            $productKey,
        );

        $values = $this->validateSubmittedFields($definition, $fieldsInput);
        $normalizedFiles = $this->validateSubmittedFiles($definition, $files);

        $fingerprint = $this->fingerprint($productKey, $form->id, $values, $normalizedFiles);
        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));
        $now = now($timezone);

        if ($this->isDuplicate($database, $connection, $client, $form, $fingerprint, $now)) {
            throw new InvalidArgumentException(
                'Une demande de devis identique vient déjà d’être envoyée. Consultez vos devis pour suivre son traitement.',
                409,
            );
        }

        $agent = $this->resolveAgent($database, $connection, $client);
        $statusId = null;
        $statusStepId = null;
        if (Schema::connection($connection)->hasTable('statuses')) {
            $status = $database->table('statuses')
                ->whereRaw('LOWER(name) = ?', ['nouveau'])
                ->orderBy('id')
                ->first(['id', 'step_id']);
            if (! $status) {
                $status = $database->table('statuses')->orderBy('id')->first(['id', 'step_id']);
            }
            $statusId = $status ? (int) $status->id : null;
            $statusStepId = $status && $status->step_id !== null ? (int) $status->step_id : null;
        }

        $reference = $this->newReference($database, $connection, $timezone);
        $productLabel = (string) self::PRODUCTS[$productKey]['label'];
        $formName = trim((string) ($form->name ?? '')) ?: $productKey;
        $formFolder = Str::slug($formName) ?: 'devis';
        $referenceFolder = Str::slug($reference) ?: 'devis';
        $disk = Storage::disk($this->diskName($environment));

        $clientName = trim(implode(' ', array_filter([
            (string) ($client->name ?? ''),
            (string) ($client->prenom ?? ''),
        ])));
        $clientPhone = trim((string) ($client->phone ?? ''));
        $identityValues = [];
        foreach ($values as $key => $value) {
            if (str_starts_with($key, 'ddc:')) {
                $fieldId = (int) substr($key, 4);
                $identityValues[$fieldId] = $value;
            }
        }

        $fieldRows = $definedDocuments = [];
        $mode = (string) ($definition['form']['mode'] ?? 'ddc');
        $allFormFields = $database->table('fields')
            ->where('form_id', $form->id)
            ->orderBy('id')
            ->get(['id', 'name', 'type']);
        $fieldInputs = [];
        foreach ($values as $key => $value) {
            if (str_starts_with($key, 'field:')) {
                $fieldInputs[(int) substr($key, 6)] = $value;
            }
        }

        $storedPaths = [];
        try {
            $leadId = $database->transaction(function () use (
                $database,
                $connection,
                $client,
                $clientName,
                $clientPhone,
                $form,
                $formFolder,
                $referenceFolder,
                $reference,
                $productLabel,
                $fingerprint,
                $now,
                $statusId,
                $statusStepId,
                $agent,
                $values,
                $identityValues,
                $fieldInputs,
                $normalizedFiles,
                $allFormFields,
                $disk,
                $mode,
                &$storedPaths,
            ): int {
                $baseSearch = trim(implode(' ', array_filter([
                    $clientName,
                    $clientPhone,
                ])));

                $leadId = (int) $database->table('leads')->insertGetId([
                    'status_id' => $statusId,
                    'source' => 'Carrez Connect',
                    'created_at' => $now,
                    'updated_at' => $now,
                    'handled_at' => $now,
                    'track_status' => 'handled',
                    'time_to_handle' => 0,
                    'form_id' => (int) $form->id,
                    'created_by' => (int) $agent->id,
                    'agent_id' => (int) $agent->id,
                    'manager_id' => null,
                    'autre' => "[Carrez Connect] Produit: {$productLabel}\nEmpreinte: {$fingerprint}",
                    'client_id' => (int) $client->id,
                    'payment_status' => 0,
                    'montant_encaisse' => 0,
                    'search_index' => Str::lower($baseSearch),
                ]);

                if ($statusStepId !== null
                    && Schema::connection($connection)->hasTable('lead_step')) {
                    $database->table('lead_step')->insert([
                        'lead_id' => $leadId,
                        'step_id' => $statusStepId,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ]);
                }

                $ddcId = (int) $database->table('ddcs')->insertGetId([
                    'created_by' => (int) $agent->id,
                    'lead_id' => $leadId,
                    'version' => 0,
                    'yousign_id' => null,
                    'status' => null,
                    'reference' => $reference,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);

                foreach ($values as $key => $value) {
                    if (! str_starts_with($key, 'ddc:') || trim($value) === '') {
                        continue;
                    }
                    $database->table('ddc_ddc_fields')->insert([
                        'ddc_id' => $ddcId,
                        'ddc_field_id' => (int) substr($key, 4),
                        'value' => $value,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ]);
                }

                $uploadedValues = [];
                foreach ($normalizedFiles as $fieldId => $file) {
                    $extension = strtolower($file->getClientOriginalExtension());
                    $originalName = trim(pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME));
                    $displayName = Str::limit($originalName !== '' ? $originalName : 'piece-jointe', 120, '');
                    $baseName = Str::slug($displayName) ?: 'piece-jointe';
                    $fileName = $baseName.'_'.Str::lower(Str::random(8)).'.'.$extension;
                    $directory = "documents/{$formFolder}/devis/{$referenceFolder}";
                    $relativePath = $directory.'/'.$fileName;
                    $storedPath = $disk->putFileAs($directory, $file, $fileName);
                    if ($storedPath === false) {
                        throw new RuntimeException('La pièce justificative n’a pas pu être enregistrée.');
                    }
                    $storedPaths[] = $storedPath;
                    $uploadedValues[(int) $fieldId] = '/storage/'.$relativePath;
                }

                $hasReceived = Schema::connection($connection)->hasColumn('field_lead', 'received');
                $hasReceivedAt = Schema::connection($connection)->hasColumn('field_lead', 'received_at');
                foreach ($allFormFields as $field) {
                    $fieldId = (int) $field->id;
                    $value = '';
                    $received = false;
                    $receivedAt = null;
                    if (isset($fieldInputs[$fieldId])) {
                        $value = $fieldInputs[$fieldId];
                    }
                    if (isset($uploadedValues[$fieldId])) {
                        $value = $uploadedValues[$fieldId];
                        $received = true;
                        $receivedAt = $now;
                    }
                    $row = [
                        'lead_id' => $leadId,
                        'field_id' => $fieldId,
                        'value' => $value,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ];
                    if ($hasReceived) {
                        $row['received'] = $received;
                    }
                    if ($hasReceivedAt) {
                        $row['received_at'] = $receivedAt;
                    }
                    $database->table('field_lead')->insert($row);
                }

                $searchValues = [];
                foreach ($identityValues as $fieldId => $value) {
                    $name = $database->table('ddc_fields')->where('id', $fieldId)->value('name');
                    if ($name && in_array(strtolower((string) $name), ['nom', 'prenom', 'email', 'telephone'], true)) {
                        $searchValues[] = $value;
                    }
                }
                $searchIndex = Str::lower(trim($baseSearch.' '.implode(' ', $searchValues)));
                $database->table('leads')->where('id', $leadId)->update(['search_index' => $searchIndex]);

                return $leadId;
            });
        } catch (Throwable $exception) {
            foreach ($storedPaths as $storedPath) {
                try {
                    $disk->delete($storedPath);
                } catch (Throwable) {
                    // Best effort cleanup.
                }
            }
            throw $exception;
        }

        $quote = $this->findQuote($link, $leadId);
        if ($quote === null) {
            throw new RuntimeException('La demande de devis est introuvable après enregistrement.');
        }

        return $quote;
    }

    /** @return array<string, mixed> */
    public function overview(PaymentCustomerLink $link): array
    {
        $quotes = $this->quotesFor($link);
        $counts = [
            'new' => 0,
            'in_progress' => 0,
            'waiting' => 0,
            'available' => 0,
            'accepted' => 0,
            'closed' => 0,
        ];
        foreach ($quotes as $quote) {
            $category = (string) ($quote['status_category'] ?? 'in_progress');
            if (isset($counts[$category])) {
                $counts[$category]++;
            }
        }

        return [
            'data' => $quotes,
            'meta' => [
                'crm_connected' => true,
                'total' => count($quotes),
                'new' => $counts['new'],
                'in_progress' => $counts['in_progress'],
                'waiting' => $counts['waiting'],
                'available' => $counts['available'],
                'accepted' => $counts['accepted'],
                'closed' => $counts['closed'],
            ],
        ];
    }

    /** @return array<string, mixed>|null */
    public function documentData(PaymentCustomerLink $link, int $leadId, ?object $user = null): ?array
    {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));

        $row = $database->table('leads as l')
            ->leftJoin('forms as f', 'f.id', '=', 'l.form_id')
            ->leftJoin('statuses as s', 's.id', '=', 'l.status_id')
            ->where('l.id', $leadId)
            ->where('l.client_id', $client->id)
            ->where('l.source', 'Carrez Connect')
            ->first([
                'l.id',
                'l.form_id',
                'l.autre',
                'l.created_at',
                'l.updated_at',
                'f.name as form_name',
                's.name as status_name',
            ]);

        if (! $row) {
            return null;
        }

        $ddc = $database->table('ddcs')
            ->where('lead_id', $row->id)
            ->orderByDesc('id')
            ->first(['id', 'reference', 'created_at']);

        $sections = [];
        $answers = [];
        if ($ddc !== null) {
            $answerRows = $database->table('ddc_ddc_fields as v')
                ->join('ddc_fields as df', 'df.id', '=', 'v.ddc_field_id')
                ->join('sections as sec', 'sec.id', '=', 'df.section_id')
                ->where('v.ddc_id', $ddc->id)
                ->where('sec.form_id', $row->form_id)
                ->orderBy('sec.order')
                ->orderBy('sec.id')
                ->orderBy('df.order')
                ->orderBy('df.id')
                ->get([
                    'v.value',
                    'df.name',
                    'df.label',
                    'df.type',
                    'sec.id as section_id',
                    'sec.name as section_name',
                ]);

            $grouped = [];
            foreach ($answerRows as $answerRow) {
                $sectionName = trim((string) $answerRow->section_name);
                if ($this->isInternalSection($sectionName)
                    || $this->normalizeFieldType((string) $answerRow->type) === 'file') {
                    continue;
                }
                $value = trim((string) $answerRow->value);
                if ($value === '') {
                    continue;
                }
                $name = trim((string) $answerRow->name);
                $label = trim((string) ($answerRow->label ?? ''));
                if ($label === '') {
                    $label = $name !== '' ? $name : 'Information';
                }
                $sectionId = (int) $answerRow->section_id;
                if (! isset($grouped[$sectionId])) {
                    $grouped[$sectionId] = [
                        'name' => $sectionName !== '' ? $sectionName : 'Informations',
                        'fields' => [],
                    ];
                }
                $grouped[$sectionId]['fields'][] = [
                    'label' => $label,
                    'value' => $value,
                ];
                $answers[] = ['name' => $name, 'label' => $label, 'value' => $value];
            }
            foreach ($grouped as $section) {
                $sections[] = $section;
            }
        }

        if ($sections === []) {
            $fieldRows = $database->table('field_lead as fl')
                ->join('fields as f', 'f.id', '=', 'fl.field_id')
                ->where('fl.lead_id', $row->id)
                ->where('f.form_id', $row->form_id)
                ->where('f.type', '!=', 'file')
                ->orderBy('f.id')
                ->get(['fl.value', 'f.name', 'f.label']);

            $fields = [];
            foreach ($fieldRows as $fieldRow) {
                $name = trim((string) $fieldRow->name);
                if (in_array($this->normalize($name), self::INTERNAL_LEAD_FIELDS, true)) {
                    continue;
                }
                $value = trim((string) $fieldRow->value);
                if ($value === '') {
                    continue;
                }
                $label = trim((string) ($fieldRow->label ?? ''));
                if ($label === '') {
                    $label = $name !== '' ? $name : 'Information';
                }
                $fields[] = ['label' => $label, 'value' => $value];
                $answers[] = ['name' => $name, 'label' => $label, 'value' => $value];
            }
            if ($fields !== []) {
                $sections[] = ['name' => 'Informations complémentaires', 'fields' => $fields];
            }
        }

        $attachments = [];
        $fileRows = $database->table('field_lead as fl')
            ->join('fields as f', 'f.id', '=', 'fl.field_id')
            ->where('fl.lead_id', $row->id)
            ->where('f.form_id', $row->form_id)
            ->where('f.type', 'file')
            ->whereNotNull('fl.value')
            ->where('fl.value', '!=', '')
            ->orderBy('f.id')
            ->get(['f.name', 'f.label']);
        foreach ($fileRows as $fileRow) {
            $label = trim((string) ($fileRow->label ?? ''));
            if ($label === '') {
                $label = trim((string) $fileRow->name);
            }
            if ($label !== '') {
                $attachments[] = $label;
            }
        }
        $attachments = array_values(array_unique($attachments));

        $lookup = [];
        foreach ($answers as $answer) {
            $nameKey = $this->answerKey($answer['name']);
            if ($nameKey !== '') {
                $lookup[$nameKey] = $answer['value'];
            }
            $labelKey = $this->answerKey($answer['label']);
            if ($labelKey !== '' && ! isset($lookup[$labelKey])) {
                $lookup[$labelKey] = $answer['value'];
            }
        }

        $identity = $this->identityFromClient($client, $user);
        $firstName = $this->pickText([
            $lookup['prenom'] ?? null,
            $lookup['firstname'] ?? null,
            $identity['first_name'],
        ]);
        $lastName = $this->pickText([
            $lookup['nom'] ?? null,
            $lookup['lastname'] ?? null,
            $lookup['nomdefamille'] ?? null,
            $identity['last_name'],
        ]);
        $email = $this->pickText([
            $lookup['email'] ?? null,
            $lookup['mail'] ?? null,
            $identity['email'],
        ]);
        $phone = $this->pickText([
            $lookup['telephone'] ?? null,
            $lookup['tel'] ?? null,
            $lookup['portable'] ?? null,
            $identity['phone'],
        ]);
        $address = $this->pickText([
            $lookup['adresse'] ?? null,
            $lookup['adressepostale'] ?? null,
            $lookup['address'] ?? null,
            $identity['address'],
        ]);
        $zipcode = $this->pickText([
            $lookup['codepostal'] ?? null,
            $lookup['zipcode'] ?? null,
            $identity['zipcode'],
        ]);
        if ($zipcode !== '' && ! str_contains($address, $zipcode)) {
            $address = trim($address.' '.$zipcode);
        }
        $fullName = trim($firstName.' '.$lastName);
        if ($fullName === '') {
            $fullName = $identity['full_name'];
        }

        $formula = $this->pickText([
            $this->firstAnswerByKeywords($answers, ['formule']),
            'Non précisée',
        ]);
        $effectiveRaw = $this->pickText([
            $this->firstAnswerByKeywords($answers, ['date effet', "date d'effet", 'datedeffet', 'effet']),
        ]);
        $effectiveDate = $effectiveRaw !== ''
            ? $this->formatDocumentDate($effectiveRaw)
            : 'Non précisée';
        $insurer = $this->pickText([
            $this->firstAnswerByKeywords($answers, ['compagnie', 'assureur']),
        ]);

        $formName = trim((string) ($row->form_name ?? ''));
        $productKey = $this->productKeyForFormName($formName);
        $productLabel = $productKey !== null
            ? (string) self::PRODUCTS[$productKey]['label']
            : $this->productLabelFromAutre((string) ($row->autre ?? ''));
        if ($productLabel === null || $productLabel === '') {
            $productLabel = $formName !== '' ? $this->prettifyFormName($formName) : 'Assurance';
        }

        $statusName = trim((string) ($row->status_name ?? '')) ?: 'Nouveau';
        $statusCategory = $this->statusCategory($statusName);
        $hasProposal = in_array($statusCategory, ['available', 'accepted'], true);
        $currency = $environment === 'france' ? 'EUR' : 'MAD';
        $amount = $hasProposal
            ? $this->numericAnswerByKeywords($answers, ['prime', 'tarif', 'montant', 'cotisation', 'prix'])
            : null;
        $guarantees = $hasProposal
            ? $this->answerValuesByKeywords($answers, ['garantie'])
            : [];

        $tariff = $hasProposal
            ? [
                'status' => 'available',
                'label' => 'Tarif proposé',
                'value' => $amount !== null
                    ? $this->formatDocumentAmount($amount, $currency)
                    : 'Disponible auprès de votre conseiller',
            ]
            : [
                'status' => 'pending',
                'label' => 'Tarif',
                'value' => 'Tarif en attente de validation',
            ];

        $reference = trim((string) ($ddc->reference ?? '')) !== ''
            ? (string) $ddc->reference
            : 'DEV-'.$row->id;
        $createdAt = $row->created_at !== null
            ? Carbon::parse((string) $row->created_at, $timezone)
            : null;
        $now = now($timezone);
        $brokerConfig = config('crm.broker', []);
        $brokerConfig = is_array($brokerConfig) ? $brokerConfig : [];

        return [
            'id' => (int) $row->id,
            'reference' => $reference,
            'title' => $hasProposal ? 'DEVIS D’ASSURANCE' : 'DEMANDE DE DEVIS',
            'subtitle' => $hasProposal
                ? 'Proposition transmise par votre conseiller'
                : 'Récapitulatif de votre demande',
            'has_proposal' => $hasProposal,
            'environment' => $environment,
            'environment_label' => $environment === 'france' ? 'France' : 'Maroc',
            'product' => $productLabel,
            'product_key' => $productKey ?? 'autres',
            'form_name' => $formName,
            'status' => $statusName,
            'status_category' => $statusCategory,
            'created_at' => $createdAt?->toIso8601String(),
            'created_at_label' => $createdAt?->format('d/m/Y à H:i'),
            'generated_at_label' => $now->format('d/m/Y à H:i'),
            'identity' => [
                'full_name' => $fullName,
                'first_name' => $firstName,
                'last_name' => $lastName,
                'email' => $email,
                'phone' => $phone,
                'address' => $address,
            ],
            'formula' => $formula,
            'effective_date' => $effectiveDate,
            'insurer' => $insurer !== '' ? $insurer : null,
            'tariff' => $tariff,
            'guarantees' => $guarantees,
            'currency' => $currency,
            'broker' => [
                'name' => $this->pickText([
                    $brokerConfig['name'] ?? null,
                    'Carrez Conseil Assurances',
                ]),
                'address' => $this->pickText([$brokerConfig['address'] ?? null]),
                'phone' => $this->pickText([$brokerConfig['phone'] ?? null]),
                'email' => $this->pickText([$brokerConfig['email'] ?? null]),
            ],
            'sections' => $sections,
            'attachments' => $attachments,
        ];
    }

    /** @return array<int, array<string, mixed>> */
    private function quotesFor(PaymentCustomerLink $link): array
    {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));

        $rows = $database->table('leads as l')
            ->leftJoin('forms as f', 'f.id', '=', 'l.form_id')
            ->leftJoin('statuses as s', 's.id', '=', 'l.status_id')
            ->where('l.client_id', $client->id)
            ->where('l.source', 'Carrez Connect')
            ->orderByDesc('l.created_at')
            ->orderByDesc('l.id')
            ->get([
                'l.id',
                'l.form_id',
                'l.autre',
                'l.created_at',
                'l.updated_at',
                'f.name as form_name',
                's.name as status_name',
            ]);

        $quotes = [];
        foreach ($rows as $row) {
            $ddc = $database->table('ddcs')
                ->where('lead_id', $row->id)
                ->orderByDesc('id')
                ->first(['reference', 'created_at', 'updated_at']);
            $formName = trim((string) ($row->form_name ?? ''));
            $productKey = $this->productKeyForFormName($formName);
            $productLabel = $productKey !== null
                ? (string) self::PRODUCTS[$productKey]['label']
                : $this->productLabelFromAutre((string) ($row->autre ?? ''));
            if ($productLabel === null || $productLabel === '') {
                $productLabel = $formName !== '' ? $this->prettifyFormName($formName) : 'Assurance';
            }

            $statusName = trim((string) ($row->status_name ?? '')) ?: 'Nouveau';
            $createdAt = $row->created_at !== null
                ? Carbon::parse((string) $row->created_at, $timezone)
                : null;
            $updatedAt = $row->updated_at !== null
                ? Carbon::parse((string) $row->updated_at, $timezone)
                : $createdAt;

            $quotes[] = [
                'id' => (int) $row->id,
                'reference' => trim((string) ($ddc->reference ?? '')) !== ''
                    ? (string) $ddc->reference
                    : 'DEV-'.$row->id,
                'product' => $productLabel,
                'product_key' => $productKey ?? 'autres',
                'form_name' => $formName,
                'status' => $statusName,
                'status_label' => $statusName,
                'status_category' => $this->statusCategory($statusName),
                'created_at' => $createdAt?->toIso8601String(),
                'updated_at' => $updatedAt?->toIso8601String(),
                'expires_at' => null,
                'amount' => null,
                'currency' => $environment === 'france' ? 'EUR' : 'MAD',
            ];
        }

        return $quotes;
    }

    /** @return array<string, mixed>|null */
    private function findQuote(PaymentCustomerLink $link, int $leadId): ?array
    {
        foreach ($this->quotesFor($link) as $quote) {
            if ((int) $quote['id'] === $leadId) {
                return $quote;
            }
        }

        return null;
    }

    /** @return array{string, string, object} */
    private function contextFor(PaymentCustomerLink $link): array
    {
        if (! $this->trustedLink($link)) {
            throw new InvalidArgumentException('Votre dossier n’est pas encore relié à un client CRM.');
        }

        $environment = (string) $link->crm_environment;
        $connection = config("crm.environments.$environment.connection");
        if (! is_string($connection) || $connection === '') {
            throw new InvalidArgumentException('Environnement CRM invalide.');
        }

        $query = DB::connection($connection)
            ->table('clients')
            ->where('id', $link->crm_customer_reference);

        if (Schema::connection($connection)->hasColumn('clients', 'deleted_at')) {
            $query->whereNull('deleted_at');
        }

        $client = $query->first();
        if (! $client) {
            throw new InvalidArgumentException('Client CRM introuvable.');
        }

        return [$environment, $connection, $client];
    }

    /** @param array<int, object> $forms */
    private function findFormForProduct(array $forms, array $names): ?object
    {
        $wanted = [];
        foreach ($names as $name) {
            $wanted[$this->normalize($name)] = true;
        }
        foreach ($forms as $form) {
            if (isset($wanted[$this->normalize((string) $form->name)])) {
                return $form;
            }
        }

        return null;
    }

    private function resolveForm(Connection $database, string $productKey, ?int $formId): object
    {
        if ($productKey === 'autres') {
            if (! $formId || $formId < 1) {
                throw new InvalidArgumentException('Sélectionnez un type d’assurance.');
            }
            $form = $database->table('forms')->where('id', $formId)->first(['id', 'name']);
            if (! $form) {
                throw new InvalidArgumentException('Formulaire d’assurance introuvable.');
            }
            $allowed = false;
            foreach ($this->extraFormsFrom($database->table('forms')->orderBy('name')->get(['id', 'name'])->all()) as $option) {
                if ((int) $option['form_id'] === (int) $form->id) {
                    $allowed = true;
                    break;
                }
            }
            if (! $allowed) {
                throw new InvalidArgumentException('Formulaire d’assurance invalide.');
            }

            return $form;
        }

        $forms = $database->table('forms')->orderBy('name')->get(['id', 'name'])->all();
        $form = $this->findFormForProduct($forms, self::PRODUCTS[$productKey]['form_names']);
        if (! $form) {
            throw new InvalidArgumentException(
                'Ce produit d’assurance n’est pas encore disponible dans votre espace.',
            );
        }

        return $form;
    }

    /**
     * @param array<int, object> $forms
     * @return array<int, array{form_id: int, name: string, label: string}>
     */
    private function extraFormsFrom(array $forms): array
    {
        $coreNames = [];
        foreach (self::PRODUCTS as $key => $definition) {
            if ($key === 'autres') {
                continue;
            }
            foreach ($definition['form_names'] as $name) {
                $coreNames[$this->normalize($name)] = true;
            }
        }

        $options = [];
        foreach ($forms as $form) {
            $name = trim((string) $form->name);
            $normalized = $this->normalize($name);
            if ($name === ''
                || isset($coreNames[$normalized])
                || in_array($normalized, self::IGNORED_FORMS, true)
                || str_starts_with($normalized, 'test')) {
                continue;
            }
            $options[] = [
                'form_id' => (int) $form->id,
                'name' => $name,
                'label' => $this->prettifyFormName($name),
            ];
        }

        usort($options, fn (array $a, array $b): int => strcasecmp($a['label'], $b['label']));

        return $options;
    }

    /** @return array<string, mixed> */
    private function buildDefinition(
        Connection $database,
        string $connection,
        string $environment,
        object $client,
        ?object $user,
        object $form,
        string $productKey,
    ): array {
        $sections = $database->table('sections')
            ->where('form_id', $form->id)
            ->orderBy('order')
            ->orderBy('id')
            ->get(['id', 'name', 'order']);

        $sectionIds = $sections->pluck('id')->map(fn ($id) => (int) $id)->all();
        $ddcRows = [];
        if ($sectionIds !== []) {
            $ddcRows = $database->table('ddc_fields as df')
                ->join('sections as s', 's.id', '=', 'df.section_id')
                ->whereIn('df.section_id', $sectionIds)
                ->orderBy('s.order')
                ->orderBy('s.id')
                ->orderBy('df.order')
                ->orderBy('df.id')
                ->get([
                    'df.id',
                    'df.name',
                    'df.label',
                    'df.type',
                    'df.required',
                    'df.fieldid',
                    's.id as section_id',
                    's.name as section_name',
                ])
                ->all();
        }

        $optionsByField = [];
        if ($ddcRows !== [] && Schema::connection($connection)->hasTable('options')) {
            $fieldIds = array_map(fn ($row) => (int) $row->id, $ddcRows);
            foreach ($database->table('options')
                ->whereIn('ddc_field_id', $fieldIds)
                ->orderBy('id')
                ->get(['ddc_field_id', 'value']) as $option) {
                $optionsByField[(int) $option->ddc_field_id][] = trim((string) $option->value);
            }
        }

        $fieldRows = $database->table('fields')
            ->where('form_id', $form->id)
            ->orderBy('id')
            ->get(['id', 'name', 'label', 'type', 'required'])
            ->all();

        $prefill = $this->prefillMap($client, $user);
        $configured = $ddcRows !== [];

        $sectionsOut = [];
        $documents = [];
        $mode = $configured ? 'ddc' : 'fields';

        if ($configured) {
            foreach ($sections as $section) {
                $sectionName = trim((string) $section->name);
                if ($this->isInternalSection($sectionName)) {
                    continue;
                }
                $fieldsOut = [];
                foreach ($ddcRows as $row) {
                    if ((int) $row->section_id !== (int) $section->id) {
                        continue;
                    }
                    $fieldName = trim((string) $row->name);
                    $label = trim((string) ($row->label ?? ''));
                    if ($label === '') {
                        $label = $fieldName;
                    }
                    $type = $this->normalizeFieldType((string) $row->type);
                    $options = $optionsByField[(int) $row->id] ?? [];
                    $normalizedName = $this->normalize($fieldName);
                    $required = (bool) $row->required
                        || in_array($normalizedName, self::IDENTITY_REQUIRED, true);
                    $fieldsOut[] = [
                        'key' => 'ddc:'.$row->id,
                        'id' => (int) $row->id,
                        'source' => 'ddc',
                        'name' => $fieldName,
                        'label' => $label,
                        'type' => $type,
                        'required' => $required,
                        'options' => $options,
                        'value' => $this->prefillValue($prefill, $fieldName),
                    ];
                }
                if ($fieldsOut === []) {
                    continue;
                }
                $sectionsOut[] = [
                    'key' => 'section:'.$section->id,
                    'id' => (int) $section->id,
                    'name' => $sectionName,
                    'optional' => $this->isOptionalSection($sectionName),
                    'fields' => $fieldsOut,
                ];
            }
        } else {
            $inputFields = [];
            foreach ($fieldRows as $field) {
                $fieldName = trim((string) $field->name);
                if (in_array($this->normalize($fieldName), self::INTERNAL_LEAD_FIELDS, true)) {
                    continue;
                }
                $type = $this->normalizeFieldType((string) $field->type);
                if ($type === 'file') {
                    continue;
                }
                $label = trim((string) ($field->label ?? ''));
                if ($label === '') {
                    $label = $fieldName;
                }
                $inputFields[] = [
                    'key' => 'field:'.$field->id,
                    'id' => (int) $field->id,
                    'source' => 'field',
                    'name' => $fieldName,
                    'label' => $label,
                    'type' => $type,
                    'required' => (bool) $field->required
                        || in_array($this->normalize($fieldName), self::IDENTITY_REQUIRED, true),
                    'options' => [],
                    'value' => $this->prefillValue($prefill, $fieldName),
                ];
            }
            if ($inputFields !== []) {
                $sectionsOut[] = [
                    'key' => 'section:fields',
                    'id' => null,
                    'name' => 'Informations complémentaires',
                    'optional' => false,
                    'fields' => $inputFields,
                ];
            }
        }

        foreach ($fieldRows as $field) {
            $label = trim((string) ($field->label ?? ''));
            if ($label === '') {
                $label = trim((string) $field->name);
            }
            if ($this->normalizeFieldType((string) $field->type) !== 'file') {
                continue;
            }
            $documents[] = [
                'key' => 'field:'.$field->id,
                'id' => (int) $field->id,
                'source' => 'field',
                'name' => trim((string) $field->name),
                'label' => $label,
                'type' => 'file',
                'required' => (bool) $field->required,
                'options' => [],
                'value' => '',
            ];
        }

        $productLabel = (string) self::PRODUCTS[$productKey]['label'];

        return [
            'product' => [
                'key' => $productKey,
                'label' => $productLabel,
            ],
            'form' => [
                'id' => (int) $form->id,
                'name' => (string) $form->name,
                'label' => $this->prettifyFormName((string) $form->name),
                'mode' => $mode,
            ],
            'sections' => $sectionsOut,
            'documents' => $documents,
            'identity' => $this->identityFromClient($client, $user),
            'environment' => $environment,
        ];
    }

    /** @return array<string, string> */
    private function validateSubmittedFields(array $definition, mixed $fieldsInput): array
    {
        $allowed = [];
        foreach ($definition['sections'] as $section) {
            foreach ($section['fields'] as $field) {
                $allowed[$field['key']] = $field;
            }
        }

        $input = $fieldsInput;
        if (is_string($input)) {
            $decoded = json_decode($input, true);
            if (! is_array($decoded)) {
                throw new InvalidArgumentException('Les informations du formulaire sont invalides.');
            }
            $input = $decoded;
        }
        if ($input === null) {
            $input = [];
        }
        if (! is_array($input)) {
            throw new InvalidArgumentException('Les informations du formulaire sont invalides.');
        }

        $normalizedInput = [];
        if (array_is_list($input)) {
            foreach ($input as $item) {
                if (! is_array($item) || ! isset($item['key'])) {
                    throw new InvalidArgumentException('Les informations du formulaire sont invalides.');
                }
                $normalizedInput[(string) $item['key']] = $item['value'] ?? null;
            }
        } else {
            $normalizedInput = $input;
        }

        $values = [];
        foreach ($normalizedInput as $key => $rawValue) {
            $key = (string) $key;
            if (! isset($allowed[$key])) {
                throw new InvalidArgumentException('Un champ du formulaire est invalide.');
            }
            if (is_array($rawValue) || is_object($rawValue)) {
                throw new InvalidArgumentException('La valeur du champ « '.$allowed[$key]['label'].' » est invalide.');
            }
            $value = $rawValue === null ? '' : trim((string) $rawValue);
            if ($value === '') {
                continue;
            }
            $field = $allowed[$key];
            $this->validateFieldValue($field, $value);
            $values[$key] = $value;
        }

        foreach ($allowed as $key => $field) {
            if (! $field['required']) {
                continue;
            }
            if (! isset($values[$key]) || trim($values[$key]) === '') {
                throw new InvalidArgumentException('Le champ « '.$field['label'].' » est obligatoire.');
            }
        }

        return $values;
    }

    private function validateFieldValue(array $field, string $value): void
    {
        $label = (string) $field['label'];
        if (mb_strlen($value) > 2000) {
            throw new InvalidArgumentException('Le champ « '.$label.' » ne doit pas dépasser 2 000 caractères.');
        }
        $type = (string) $field['type'];
        if ($type === 'email' && ! filter_var($value, FILTER_VALIDATE_EMAIL)) {
            throw new InvalidArgumentException('Le champ « '.$label.' » doit contenir une adresse e-mail valide.');
        }
        if ($type === 'number' && ! is_numeric(str_replace(',', '.', $value))) {
            throw new InvalidArgumentException('Le champ « '.$label.' » doit contenir un nombre valide.');
        }
        if ($type === 'date') {
            try {
                $date = Carbon::parse($value);
            } catch (Throwable) {
                throw new InvalidArgumentException('Le champ « '.$label.' » doit contenir une date valide.');
            }
            if ($date->year < 1900 || $date->year > 2100) {
                throw new InvalidArgumentException('Le champ « '.$label.' » doit contenir une date valide.');
            }
        }
        if ($type === 'select' && $field['options'] !== [] && ! in_array($value, $field['options'], true)) {
            throw new InvalidArgumentException('La valeur sélectionnée pour « '.$label.' » est invalide.');
        }
        if ($type === 'checkbox') {
            $normalized = Str::lower($value);
            if (! in_array($normalized, ['0', '1', 'true', 'false', 'on', 'off', 'oui', 'non'], true)) {
                if ($field['options'] === [] || ! in_array($value, $field['options'], true)) {
                    throw new InvalidArgumentException('La valeur du champ « '.$label.' » est invalide.');
                }
            }
        }
    }

    /**
     * @param array<int|string, mixed> $files
     * @return array<int, UploadedFile>
     */
    private function validateSubmittedFiles(array $definition, array $files): array
    {
        $documents = [];
        foreach ($definition['documents'] as $document) {
            $documents[(int) $document['id']] = $document;
        }

        if (count($files) > self::MAX_ATTACHMENTS) {
            throw new InvalidArgumentException(
                'Vous pouvez joindre jusqu’à '.self::MAX_ATTACHMENTS.' pièces justificatives.',
            );
        }

        $normalized = [];
        foreach ($files as $key => $file) {
            if (is_array($file)) {
                $flat = array_values(array_filter($file, fn ($item) => $item instanceof UploadedFile));
                if (count($flat) !== 1) {
                    throw new InvalidArgumentException('Une seule pièce justificative est autorisée par document.');
                }
                $file = $flat[0];
            }
            if (! $file instanceof UploadedFile) {
                continue;
            }
            $fieldKey = is_string($key) ? trim($key) : (string) $key;
            if (str_contains($fieldKey, ':')) {
                $fieldKey = substr($fieldKey, strpos($fieldKey, ':') + 1);
            }
            if (! ctype_digit($fieldKey) || ! isset($documents[(int) $fieldKey])) {
                throw new InvalidArgumentException('Le document joint n’est pas associé à ce formulaire.');
            }
            $document = $documents[(int) $fieldKey];
            $extension = strtolower((string) $file->getClientOriginalExtension());
            if (! in_array($extension, self::ATTACHMENT_EXTENSIONS, true)) {
                throw new InvalidArgumentException(
                    'Le document « '.$document['label'].' » doit être au format PDF, JPG ou PNG.',
                );
            }
            if ($file->getSize() > 10 * 1024 * 1024) {
                throw new InvalidArgumentException(
                    'Le document « '.$document['label'].' » ne doit pas dépasser 10 Mo.',
                );
            }
            $normalized[(int) $fieldKey] = $file;
        }

        foreach ($documents as $fieldId => $document) {
            if ($document['required'] && ! isset($normalized[$fieldId])) {
                throw new InvalidArgumentException(
                    'Le document « '.$document['label'].' » est obligatoire.',
                );
            }
        }

        return $normalized;
    }

    /** @param array<int, UploadedFile> $files */
    private function fingerprint(string $productKey, int $formId, array $values, array $files): string
    {
        ksort($values);
        $fileNames = [];
        foreach ($files as $fieldId => $file) {
            $fileNames[$fieldId] = $file->getClientOriginalName().':'.$file->getSize();
        }
        ksort($fileNames);

        return sha1(json_encode([
            'product' => $productKey,
            'form' => $formId,
            'values' => $values,
            'files' => $fileNames,
        ], JSON_UNESCAPED_UNICODE));
    }

    private function isDuplicate(
        Connection $database,
        string $connection,
        object $client,
        object $form,
        string $fingerprint,
        Carbon $now,
    ): bool {
        if (! Schema::connection($connection)->hasColumn('leads', 'autre')) {
            return false;
        }

        return $database->table('leads')
            ->where('client_id', $client->id)
            ->where('form_id', $form->id)
            ->where('source', 'Carrez Connect')
            ->where('created_at', '>=', $now->copy()->subMinutes(self::DUPLICATE_WINDOW_MINUTES))
            ->where('autre', 'like', '%Empreinte: '.$fingerprint.'%')
            ->exists();
    }

    private function resolveAgent(Connection $database, string $connection, object $client): object
    {
        $auth = Schema::connection('crm_auth')->hasTable('users');
        if (! $auth) {
            throw new InvalidArgumentException('Aucun conseiller CRM actif n’est disponible.');
        }

        $userQuery = DB::connection('crm_auth')->table('users');
        $hasActive = Schema::connection('crm_auth')->hasColumn('users', 'is_active');
        $hasDeleted = Schema::connection('crm_auth')->hasColumn('users', 'deleted_at');
        $activeQuery = clone $userQuery;
        if ($hasActive) {
            $activeQuery->where('is_active', 1);
        }
        if ($hasDeleted) {
            $activeQuery->whereNull('deleted_at');
        }

        $clientUserId = isset($client->user_id) ? (int) $client->user_id : 0;
        if ($clientUserId > 0) {
            $advisor = (clone $activeQuery)->where('id', $clientUserId)->first(['id', 'name']);
            if ($advisor) {
                return $advisor;
            }
        }

        $roleTables = Schema::connection('crm_auth')->hasTable('roles')
            && Schema::connection('crm_auth')->hasTable('model_has_roles')
            && Schema::connection('crm_auth')->hasTable('users');
        if ($roleTables) {
            $roleIds = DB::connection('crm_auth')->table('roles')
                ->where(function ($query) {
                    $query->whereRaw('LOWER(name) LIKE ?', ['%agent%'])
                        ->orWhereRaw('LOWER(name) LIKE ?', ['%conseiller%'])
                        ->orWhereRaw('LOWER(name) LIKE ?', ['%commercial%'])
                        ->orWhereRaw('LOWER(name) LIKE ?', ['%supervisor%']);
                })
                ->orderBy('id')
                ->pluck('id')
                ->all();
            if ($roleIds !== []) {
                $userId = DB::connection('crm_auth')->table('model_has_roles')
                    ->whereIn('role_id', $roleIds)
                    ->orderBy('role_id')
                    ->orderBy('model_id')
                    ->value('model_id');
                if ($userId) {
                    $advisor = (clone $activeQuery)->where('id', (int) $userId)->first(['id', 'name']);
                    if ($advisor) {
                        return $advisor;
                    }
                }
            }
        }

        $fallback = (clone $activeQuery)->orderBy('id')->first(['id', 'name']);
        if (! $fallback) {
            throw new InvalidArgumentException('Aucun conseiller CRM actif n’est disponible.');
        }

        return $fallback;
    }

    private function newReference(Connection $database, string $connection, string $timezone): string
    {
        if (! Schema::connection($connection)->hasTable('ddcs')) {
            return 'DEV-'.now($timezone)->format('Ymd').'-'.Str::upper(Str::random(6));
        }

        do {
            $reference = 'DEV-'.now($timezone)->format('Ymd').'-'.Str::upper(Str::random(6));
        } while ($database->table('ddcs')->where('reference', $reference)->exists());

        return $reference;
    }

    private function productKeyForFormName(string $formName): ?string
    {
        $normalized = $this->normalize($formName);
        foreach (self::PRODUCTS as $key => $definition) {
            if ($key === 'autres') {
                continue;
            }
            foreach ($definition['form_names'] as $name) {
                if ($this->normalize($name) === $normalized) {
                    return $key;
                }
            }
        }

        return null;
    }

    private function productLabelFromAutre(string $autre): ?string
    {
        if (preg_match('/Produit\s*:\s*(.+)/u', $autre, $matches)) {
            return trim($matches[1]);
        }

        return null;
    }

    private function statusCategory(string $statusName): string
    {
        $normalized = $this->normalize($statusName);
        if (str_contains($normalized, 'nouveau')) {
            return 'new';
        }
        if (str_contains($normalized, 'devis signe') || str_contains($normalized, 'dossier complet')) {
            return 'accepted';
        }
        if (str_contains($normalized, 'devis envoye')) {
            return 'available';
        }
        if (str_contains($normalized, 'attente') || str_contains($normalized, 'relanc')) {
            return 'waiting';
        }
        if (str_contains($normalized, 'perdu')
            || str_contains($normalized, 'inexploitable')
            || str_contains($normalized, 'annul')
            || str_contains($normalized, 'rejet')
            || str_contains($normalized, 'resili')
            || str_contains($normalized, 'contentieux')
            || str_contains($normalized, 'impaye')
            || str_contains($normalized, 'doublon')
            || str_contains($normalized, 'pas de demande')
            || str_contains($normalized, 'echec')) {
            return 'closed';
        }

        return 'in_progress';
    }

    private function prefillMap(object $client, ?object $user): array
    {
        $lastName = trim((string) ($client->name ?? ''));
        $firstName = trim((string) ($client->prenom ?? ''));
        if ($firstName === '' && $user) {
            $firstName = trim((string) ($user->name ?? ''));
            if (str_contains($firstName, ' ')) {
                $parts = preg_split('/\s+/', $firstName, 2);
                $firstName = (string) ($parts[0] ?? '');
                if ($lastName === '') {
                    $lastName = (string) ($parts[1] ?? '');
                }
            }
        }
        $email = trim((string) ($client->email ?? ''));
        if ($email === '' && $user) {
            $email = trim((string) ($user->email ?? ''));
        }
        $phone = trim((string) ($client->phone ?? ''));
        if ($phone === '' && $user) {
            $phone = trim((string) ($user->phone ?? ''));
        }
        $address = trim((string) ($client->adresse_postale ?? ''));
        if ($address === '') {
            $address = trim((string) ($client->address ?? ''));
        }
        $birthDate = $client->date_naissance ?? null;
        if ($birthDate instanceof \DateTimeInterface) {
            $birthDate = $birthDate->format('Y-m-d');
        }
        $birthDate = is_string($birthDate) ? substr(trim($birthDate), 0, 10) : '';

        return [
            'nom' => $lastName,
            'prenom' => $firstName,
            'email' => $email,
            'telephone' => $phone,
            'tel' => $phone,
            'portable' => $phone,
            'civilite' => trim((string) ($client->civilite ?? '')),
            'datenaissance' => $birthDate,
            'date_naissance' => $birthDate,
            'lieu_naissance' => trim((string) ($client->lieu_naissance ?? '')),
            'profession' => trim((string) ($client->profession ?? '')),
            'adresse' => $address,
            'adresse_postale' => $address,
            'address' => $address,
            'code_postal' => trim((string) ($client->zipcode ?? '')),
            'codepostal' => trim((string) ($client->zipcode ?? '')),
            'zipcode' => trim((string) ($client->zipcode ?? '')),
        ];
    }

    private function prefillValue(array $prefill, string $fieldName): string
    {
        $normalized = $this->normalize($fieldName);
        $normalized = preg_replace('/[^a-z0-9_]/', '', $normalized) ?? $normalized;

        return (string) ($prefill[$normalized] ?? '');
    }

    /** @return array<string, string> */
    private function identityFromClient(object $client, ?object $user): array
    {
        $prefill = $this->prefillMap($client, $user);
        $fullName = trim($prefill['prenom'].' '.$prefill['nom']);

        return [
            'full_name' => $fullName,
            'first_name' => $prefill['prenom'],
            'last_name' => $prefill['nom'],
            'email' => $prefill['email'],
            'phone' => $prefill['telephone'],
            'civilite' => $prefill['civilite'],
            'address' => $prefill['adresse'],
            'zipcode' => $prefill['code_postal'],
            'birth_date' => $prefill['datenaissance'],
            'profession' => $prefill['profession'],
        ];
    }

    private function normalizeFieldType(string $type): string
    {
        $normalized = $this->normalize($type);
        return match ($normalized) {
            'email' => 'email',
            'number', 'numeric', 'integer' => 'number',
            'date' => 'date',
            'select', 'radio' => 'select',
            'checkbox', 'boolean', 'bool' => 'checkbox',
            'file', 'upload', 'document' => 'file',
            default => 'text',
        };
    }

    private function isInternalSection(string $name): bool
    {
        return in_array($this->normalize($name), self::INTERNAL_SECTIONS, true);
    }

    private function isOptionalSection(string $name): bool
    {
        $normalized = $this->normalize($name);
        foreach (self::OPTIONAL_SECTION_PATTERNS as $pattern) {
            if (preg_match($pattern, $normalized)) {
                return true;
            }
        }

        return false;
    }

    private function prettifyFormName(string $name): string
    {
        $clean = trim($name);
        if ($clean === '') {
            return 'Assurance';
        }
        $known = [
            'mrh' => 'Multirisque Habitation',
            'sante' => 'Santé',
            'vtc' => 'VTC',
            'rc-pro' => 'RC Professionnelle',
            'rc-pro-convoyage' => 'RC Pro Convoyage',
            'rc-circulation-convoyage' => 'RC Circulation Convoyage',
            'mri-copropriete' => 'MRI Copropriété',
            'mri-multirisque-immeuble' => 'MRI Multirisque Immeuble',
            'pno-proprietaire-non-occupant' => 'PNO Propriétaire Non Occupant',
            'assurance-loyers-impayes' => 'Assurance Loyers Impayés',
            'assurance-w-garage' => 'Assurance W Garage',
            'transport-de-voyageurs' => 'Transport de Voyageurs',
            'transport-de-marchandises' => 'Transport de Marchandises',
            'transport-scolaire' => 'Transport Scolaire',
            'tous-risques-chantier' => 'Tous Risques Chantier',
            'responsabilite-des-dirigeants' => 'Responsabilité des Dirigeants',
            'assurance-flotte-de-vehicules-de-prestige' => 'Flotte de Véhicules de Prestige',
            'assurance-preparateur-automobile' => 'Assurance Préparateur Automobile',
            'assurance-centre-de-lavage' => 'Assurance Centre de Lavage',
            'assurance-controle-technique' => 'Assurance Contrôle Technique',
            'assurance-marchand-de-biens' => 'Assurance Marchand de Biens',
            'marchand-de-biens' => 'Marchand de Biens',
            'assurance-promoteur-immobilier' => 'Assurance Promoteur Immobilier',
            'promoteur-immobilier' => 'Promoteur Immobilier',
            'architecte' => 'Architecte',
            'aviation' => 'Aviation',
            'energie' => 'Énergie',
            'finance' => 'Finance',
            'plaisance' => 'Plaisance',
            'informatique' => 'Informatique',
            'formation' => 'Formation',
            'securite' => 'Sécurité',
            'nettoyage' => 'Nettoyage',
            'immobilier' => 'Immobilier',
            'ambulance' => 'Ambulance',
            'taxi' => 'Taxi',
            'camion' => 'Camion',
            'flotte' => 'Flotte',
            'flotte-automobile' => 'Flotte Automobile',
            'flotte-poids-lourds' => 'Flotte Poids Lourds',
            'deux-roues-professionnels' => 'Deux-Roues Professionnels',
            'vehicules-de-collection' => 'Véhicules de Collection',
            'vehicules-speciaux' => 'Véhicules Spéciaux',
            'engins-agricoles' => 'Engins Agricoles',
            'engins-de-chantier' => 'Engins de Chantier',
            'materiel-de-chantier' => 'Matériel de Chantier',
            'dommages-ouvrage' => 'Dommages Ouvrage',
            'assurance-credit' => 'Assurance Crédit',
            'assurance-fraude' => 'Assurance Fraude',
            'assurance-immobilier' => 'Assurance Immobilier',
            'assurance-industrielle' => 'Assurance Industrielle',
            'assurance-evenementiel' => 'Assurance Événementiel',
            'assurance-hotellerie' => 'Assurance Hôtellerie',
            'assurance-restaurants' => 'Assurance Restaurants',
            'assurance-commerces' => 'Assurance Commerces',
            'assurance-bureaux' => 'Assurance Bureaux',
            'assurance-location-automobile' => 'Assurance Location Automobile',
            'assurance-bris-de-machines' => 'Assurance Bris de Machines',
            'assurance-marchandises' => 'Assurance Marchandises',
            'assurance-parc-automobile' => 'Assurance Parc Automobile',
            'assurance-vacance-locative' => 'Assurance Vacance Locative',
            'assurance-associations' => 'Assurance Associations',
            'assurance-environnement' => 'Assurance Environnement',
            'assurance-carrosserie' => 'Assurance Carrosserie',
            'assurance-depannage-remorquage' => 'Assurance Dépannage Remorquage',
            'assurance-garage-automobile' => 'Assurance Garage Automobile',
            'multirisque-garage' => 'Multirisque Garage',
            'multirisque-locaux-commerciaux' => 'Multirisque Locaux Commerciaux',
            'perte-d-exploitation' => 'Perte d’Exploitation',
            'protection-juridique' => 'Protection Juridique',
            'bureau-d-etudes' => 'Bureau d’Études',
            'constructeur-de-maisons-individuelles' => 'Constructeur de Maisons Individuelles',
            'auto-ecole' => 'Auto-École',
            'professions-liberales' => 'Professions Libérales',
            'services-a-la-personne' => 'Services à la Personne',
            'dommages-aux-vehicules-confies' => 'Dommages aux Véhicules Confiés',
            'livraison' => 'Livraison',
            'depannage' => 'Dépannage',
            'garage-automobile' => 'Garage Automobile',
            'negociant-automobile' => 'Négociant Automobile',
            'convoyage' => 'Convoyage',
            'jeune_assure' => 'Jeune Assuré',
            'risque_aggreve' => 'Risque Aggravé',
            'tpm' => 'TPM',
            'dele' => 'DELE',
            'societe' => 'Société',
            'decennale' => 'Décennale',
            'obseques' => 'Obsèques',
            'emprunteur' => 'Emprunteur',
            'scolaire' => 'Scolaire',
            'prevoyance' => 'Prévoyance',
            'voyage' => 'Voyage',
            'temps' => 'Tempo',
            'tempo' => 'Tempo',
        ];
        $normalized = $this->normalize($clean);
        if (isset($known[$normalized])) {
            return $known[$normalized];
        }

        return ucwords(str_replace(['-', '_'], ' ', $clean));
    }

    /** @param array<int, mixed> $values */
    private function pickText(array $values): string
    {
        foreach ($values as $value) {
            $text = trim((string) ($value ?? ''));
            if ($text !== '') {
                return $text;
            }
        }

        return '';
    }

    private function answerKey(string $value): string
    {
        $normalized = $this->normalize($value);

        return preg_replace('/[^a-z0-9]/', '', $normalized) ?? '';
    }

    /** @param array<int, array{name: string, label: string, value: string}> $answers */
    private function firstAnswerByKeywords(array $answers, array $keywords): ?string
    {
        $normalizedKeywords = array_values(array_filter(array_map(
            fn (string $keyword): string => $this->answerKey($keyword),
            $keywords,
        )));
        foreach ($answers as $answer) {
            $haystack = $this->answerKey($answer['name'].' '.$answer['label']);
            foreach ($normalizedKeywords as $keyword) {
                if (str_contains($haystack, $keyword)) {
                    return $answer['value'];
                }
            }
        }

        return null;
    }

    /** @param array<int, array{name: string, label: string, value: string}> $answers */
    private function numericAnswerByKeywords(array $answers, array $keywords): ?float
    {
        foreach ($answers as $answer) {
            $haystack = $this->answerKey($answer['name'].' '.$answer['label']);
            $matches = false;
            foreach ($keywords as $keyword) {
                if (str_contains($haystack, $this->answerKey($keyword))) {
                    $matches = true;
                    break;
                }
            }
            if (! $matches) {
                continue;
            }

            $raw = str_replace(' ', '', $answer['value']);
            if (str_contains($raw, ',') && str_contains($raw, '.')) {
                $raw = str_replace('.', '', $raw);
            }
            $raw = str_replace(',', '.', $raw);
            $raw = preg_replace('/[^0-9.\-]/', '', $raw) ?? '';
            if ($raw !== '' && is_numeric($raw)) {
                return (float) $raw;
            }
        }

        return null;
    }

    /**
     * @param array<int, array{name: string, label: string, value: string}> $answers
     * @return array<int, string>
     */
    private function answerValuesByKeywords(array $answers, array $keywords): array
    {
        $values = [];
        foreach ($answers as $answer) {
            $haystack = $this->answerKey($answer['name'].' '.$answer['label']);
            foreach ($keywords as $keyword) {
                if (str_contains($haystack, $this->answerKey($keyword))) {
                    $values[] = $answer['value'];
                    break;
                }
            }
        }

        return array_values(array_unique($values));
    }

    private function formatDocumentDate(string $value): string
    {
        try {
            return Carbon::parse($value)->format('d/m/Y');
        } catch (Throwable) {
            return $value;
        }
    }

    private function formatDocumentAmount(float $amount, string $currency): string
    {
        return number_format($amount, 2, ',', ' ').' '.$currency;
    }

    private function normalize(string $value): string
    {
        return Str::lower(Str::ascii(trim($value)));
    }

    private function diskName(string $environment): string
    {
        return 'crm_documents_'.$environment;
    }
}
