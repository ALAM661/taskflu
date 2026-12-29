<?php

namespace App\Services\Crm;

use App\Models\PaymentCustomerLink;
use Illuminate\Database\Connection;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\Str;
use InvalidArgumentException;
use RuntimeException;
use Throwable;

class CrmClaimService
{
    private const CLOSED_STATUS_IDS = [46, 77, 78, 79, 80, 81, 83, 84, 85, 86, 87];

    private const CLAIM_TYPE_NAMES = [
        'Sinistres',
        'Accompagnement en cas de sinistre',
    ];

    private const ATTACHMENT_EXTENSIONS = ['pdf', 'jpg', 'jpeg', 'png'];

    private const MAX_ATTACHMENTS = 5;

    public function trustedLink(?PaymentCustomerLink $link): bool
    {
        return $link !== null
            && in_array($link->source, ['crm', 'carrez_pay_manager'], true)
            && is_string($link->crm_environment)
            && in_array($link->crm_environment, ['maroc', 'france'], true)
            && trim((string) $link->crm_customer_reference) !== '';
    }

    /** @return array<string, mixed> */
    public function overview(PaymentCustomerLink $link): array
    {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $contracts = $this->contractsForContext($database, $connection, (int) $client->id);
        $claimTypes = $this->claimTypesForContext($database);
        $claims = $this->claimsForContext(
            $database,
            $connection,
            $environment,
            (int) $client->id,
            array_column($claimTypes, 'id'),
            $contracts,
        );

        return [
            'data' => $claims,
            'contracts' => $contracts,
            'claim_types' => $claimTypes,
            'meta' => $this->metaFor($claims, true),
        ];
    }

    /** @return array<string, mixed> */
    public function create(
        PaymentCustomerLink $link,
        int $contractId,
        int $claimTypeId,
        string $incidentDate,
        string $location,
        string $description,
        array $attachments = [],
    ): array {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);
        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));

        $claimTypes = $this->claimTypesForContext($database);
        $claimType = collect($claimTypes)->firstWhere('id', $claimTypeId);
        if (! $claimType) {
            throw new InvalidArgumentException('Type de sinistre invalide.');
        }

        $leadQuery = $database->table('leads as l')
            ->leftJoin('forms as f', 'f.id', '=', 'l.form_id')
            ->where('l.id', $contractId)
            ->where('l.client_id', $client->id);

        if (Schema::connection($connection)->hasColumn('leads', 'status_id')) {
            $leadQuery->whereNotIn('l.status_id', self::CLOSED_STATUS_IDS);
        }

        $lead = $leadQuery->first(['l.id', 'l.form_id', 'f.name as form_name']);
        if (! $lead) {
            throw new InvalidArgumentException('Contrat introuvable ou inactif.');
        }

        if (count($attachments) > self::MAX_ATTACHMENTS) {
            throw new InvalidArgumentException('Vous pouvez joindre jusqu’à 5 pièces justificatives.');
        }

        $files = [];
        foreach ($attachments as $attachment) {
            if (! $attachment instanceof UploadedFile
                || ! in_array(strtolower($attachment->getClientOriginalExtension()), self::ATTACHMENT_EXTENSIONS, true)) {
                throw new InvalidArgumentException('Les pièces justificatives doivent être au format PDF, JPG ou PNG.');
            }
            $files[] = $attachment;
        }

        $formName = trim((string) ($lead->form_name ?? '')) ?: 'Contrat';
        $preview = $this->contractPreview($database, $connection, (int) $lead->id);
        $contractLabel = $this->contractLabel($formName, (int) $lead->id, $preview['partner'] ?? null);
        $reference = $this->newReference($database, $timezone);
        $now = now($timezone);
        $statusId = $this->newStatusId($database);
        $subject = Str::limit(
            "Déclaration de sinistre — {$formName} — {$incidentDate}",
            250,
            '',
        );

        $body = implode("\n", [
            'Déclaration de sinistre depuis l’application mobile Carrez Connect',
            '',
            'Type de sinistre : '.$claimType['name'],
            'Contrat : '.$contractLabel,
            'Date du sinistre : '.$incidentDate,
            'Lieu du sinistre : '.$location,
            'Description du sinistre :',
            $description,
        ]);

        $clientName = trim(implode(' ', array_filter([
            trim((string) ($client->prenom ?? '')),
            trim((string) ($client->name ?? '')),
        ])));

        $storedPaths = [];
        $disk = Storage::disk($this->diskName($environment));

        try {
            $claimId = $database->transaction(function () use (
                $database,
                $connection,
                $lead,
                $formName,
                $preview,
                $reference,
                $now,
                $subject,
                $body,
                $claimTypeId,
                $statusId,
                $clientName,
                $files,
                $disk,
                &$storedPaths,
            ): int {
                $claimId = (int) $database->table('reclamations')->insertGetId([
                    'subject' => $subject,
                    'description' => $body,
                    'source' => 'email',
                    'treat_before' => $now->copy()->addMonths(2),
                    'type_id' => $claimTypeId,
                    'lead_id' => (int) $lead->id,
                    'status_id' => $statusId,
                    'resume' => 'Déclaration de sinistre mobile Carrez Connect',
                    'name' => $clientName !== '' ? $clientName : null,
                    'partenaire' => $preview['partner'] ?? null,
                    'refrence_dossier' => $reference,
                    'observations' => 'Déclaré depuis l’application mobile Carrez Connect',
                    'niveau' => 'niveau_0',
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);

                $formFolder = Str::slug($formName) ?: 'contrats';
                $referenceFolder = Str::slug($reference) ?: (string) $claimId;

                foreach ($files as $index => $file) {
                    $extension = strtolower($file->getClientOriginalExtension());
                    $originalName = trim(pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME));
                    $displayName = Str::limit($originalName !== '' ? $originalName : 'piece-jointe', 120, '');
                    $baseName = Str::slug($displayName) ?: 'piece-jointe';
                    $fileName = $baseName.'_'.Str::lower(Str::random(8)).'.'.$extension;
                    $directory = "documents/{$formFolder}/sinistres/{$referenceFolder}";
                    $relativePath = $directory.'/'.$fileName;

                    $storedPath = $disk->putFileAs($directory, $file, $fileName);
                    if ($storedPath === false) {
                        throw new RuntimeException('La pièce justificative n’a pas pu être enregistrée.');
                    }
                    $storedPaths[] = $storedPath;

                    $fieldName = 'sinistre_'.$claimId.'_'.($index + 1);
                    $fieldLabel = Str::limit($displayName !== '' ? $displayName : 'Pièce justificative', 250, '');
                    $fieldId = (int) $database->table('fields')->insertGetId([
                        'name' => $fieldName,
                        'type' => 'file',
                        'value' => null,
                        'required' => false,
                        'form_id' => $lead->form_id,
                        'label' => $fieldLabel,
                        'fieldid' => $fieldName,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ]);

                    $pivot = [
                        'lead_id' => (int) $lead->id,
                        'field_id' => $fieldId,
                        'value' => '/storage/'.$relativePath,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ];
                    if (Schema::connection($connection)->hasColumn('field_lead', 'received')) {
                        $pivot['received'] = true;
                    }
                    if (Schema::connection($connection)->hasColumn('field_lead', 'received_at')) {
                        $pivot['received_at'] = $now;
                    }
                    $database->table('field_lead')->insert($pivot);
                }

                return $claimId;
            });
        } catch (Throwable $exception) {
            foreach ($storedPaths as $storedPath) {
                try {
                    $disk->delete($storedPath);
                } catch (Throwable) {
                    // Cleanup is best effort; the original failure is more useful.
                }
            }

            throw $exception;
        }

        $contracts = $this->contractsForContext($database, $connection, (int) $client->id);
        $claim = $this->findClaim(
            $database,
            $connection,
            $environment,
            (int) $client->id,
            $claimId,
            $contracts,
        );
        if ($claim === null) {
            throw new RuntimeException('La déclaration de sinistre est introuvable après enregistrement.');
        }

        return $claim;
    }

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

        $client = $query->first(['id', 'name', 'prenom']);
        if (! $client) {
            throw new InvalidArgumentException('Client CRM introuvable.');
        }

        return [$environment, $connection, $client];
    }

    /** @return array<int, array<string, mixed>> */
    private function contractsForContext(
        Connection $database,
        string $connection,
        int $clientId,
    ): array {
        $query = $database->table('leads as l')
            ->leftJoin('forms as f', 'f.id', '=', 'l.form_id')
            ->where('l.client_id', $clientId);

        if (Schema::connection($connection)->hasColumn('leads', 'status_id')) {
            $query->whereNotIn('l.status_id', self::CLOSED_STATUS_IDS);
        }

        $rows = $query->orderByRaw('COALESCE(l.updated_at, l.created_at) DESC')
            ->orderByDesc('l.id')
            ->get(['l.id', 'l.form_id', 'f.name as form_name']);

        $contracts = [];
        foreach ($rows as $row) {
            $formName = trim((string) ($row->form_name ?? '')) ?: 'Contrat';
            $preview = $this->contractPreview($database, $connection, (int) $row->id);
            $contracts[] = [
                'id' => (int) $row->id,
                'label' => $this->contractLabel($formName, (int) $row->id, $preview['partner'] ?? null),
                'form_name' => $formName,
                'partner' => $preview['partner'] ?? null,
                'reference' => 'CRM-'.$row->id,
            ];
        }

        return $contracts;
    }

    /** @return array{partner: string|null, contract_number: string|null} */
    private function contractPreview(
        Connection $database,
        string $connection,
        int $leadId,
    ): array {
        if (! Schema::connection($connection)->hasTable('fields')
            || ! Schema::connection($connection)->hasTable('field_lead')) {
            return ['partner' => null, 'contract_number' => null];
        }

        $rows = $database->table('field_lead as fl')
            ->join('fields as f', 'f.id', '=', 'fl.field_id')
            ->where('fl.lead_id', $leadId)
            ->whereNotNull('fl.value')
            ->where('fl.value', '!=', '')
            ->get(['f.name as field_name', 'fl.value']);

        $values = [];
        foreach ($rows as $row) {
            $key = $this->normalize((string) $row->field_name);
            $value = trim((string) $row->value);
            if ($value !== '' && ! str_starts_with($value, '/storage/') && ! isset($values[$key])) {
                $values[$key] = $value;
            }
        }

        $partner = $values['partenaire']
            ?? $values['compagnie']
            ?? $values['assureur']
            ?? null;
        $contractNumber = $values['numero_contrat']
            ?? $values['num_contrat']
            ?? $values['n_contrat']
            ?? $values['numero_de_contrat']
            ?? null;

        return [
            'partner' => $partner !== null ? Str::limit($partner, 120, '') : null,
            'contract_number' => $contractNumber !== null ? Str::limit($contractNumber, 120, '') : null,
        ];
    }

    private function contractLabel(string $formName, int $leadId, ?string $partner): string
    {
        $parts = [$formName];
        if ($partner !== null && trim($partner) !== '') {
            $parts[] = trim($partner);
        }
        $parts[] = 'Dossier #'.$leadId;

        return implode(' · ', $parts);
    }

    /** @return array<int, array{id: int, name: string}> */
    private function claimTypesForContext(Connection $database): array
    {
        if (! Schema::connection($database->getName())->hasTable('types')) {
            return [];
        }

        $wanted = [];
        foreach (self::CLAIM_TYPE_NAMES as $name) {
            $wanted[$this->normalize($name)] = $name;
        }

        $found = [];
        foreach ($database->table('types')->get(['id', 'name']) as $type) {
            $normalized = $this->normalize((string) $type->name);
            if (isset($wanted[$normalized]) && ! isset($found[$normalized])) {
                $found[$normalized] = [
                    'id' => (int) $type->id,
                    'name' => trim((string) $type->name),
                ];
            }
        }

        $ordered = [];
        foreach ($wanted as $normalized => $name) {
            if (isset($found[$normalized])) {
                $ordered[] = $found[$normalized];
            }
        }

        return $ordered;
    }

    /** @param array<int, int> $typeIds */
    private function claimsForContext(
        Connection $database,
        string $connection,
        string $environment,
        int $clientId,
        array $typeIds,
        array $contracts,
    ): array {
        if ($typeIds === []) {
            return [];
        }

        $rows = $database->table('reclamations as r')
            ->join('leads as l', 'l.id', '=', 'r.lead_id')
            ->leftJoin('forms as f', 'f.id', '=', 'l.form_id')
            ->leftJoin('types as t', 't.id', '=', 'r.type_id')
            ->leftJoin('reclamation_statuses as s', 's.id', '=', 'r.status_id')
            ->where('l.client_id', $clientId)
            ->whereIn('r.type_id', array_map('intval', $typeIds))
            ->orderByDesc('r.created_at')
            ->orderByDesc('r.id')
            ->get([
                'r.id',
                'r.lead_id',
                'r.subject',
                'r.description',
                'r.refrence_dossier',
                'r.created_at',
                'r.updated_at',
                'r.type_id',
                't.name as type_name',
                's.name as status_name',
                'f.name as form_name',
            ]);

        $contractLabels = [];
        foreach ($contracts as $contract) {
            $contractLabels[$contract['id']] = $contract['label'];
        }

        $timezone = (string) config("crm.environments.$environment.timezone", config('app.timezone'));
        $claims = [];

        foreach ($rows as $row) {
            $claimId = (int) $row->id;
            $formName = trim((string) ($row->form_name ?? '')) ?: 'Contrat';
            $statusName = trim((string) ($row->status_name ?? '')) ?: 'Nouvelle';
            $description = (string) $row->description;
            $subject = trim((string) $row->subject);

            $attachments = $this->attachmentsFor(
                $database,
                $connection,
                $environment,
                $clientId,
                (int) $row->lead_id,
                $claimId,
            );

            $claims[] = [
                'id' => $claimId,
                'reference' => trim((string) $row->refrence_dossier) !== ''
                    ? (string) $row->refrence_dossier
                    : 'REC-'.$claimId,
                'subject' => $subject !== '' ? $subject : 'Déclaration de sinistre',
                'claim_type' => trim((string) ($row->type_name ?? '')) ?: 'Sinistres',
                'contract_id' => (int) $row->lead_id,
                'contract_label' => $contractLabels[(int) $row->lead_id]
                    ?? $this->contractLabel($formName, (int) $row->lead_id, null),
                'status' => $statusName,
                'status_category' => $this->statusCategory($statusName),
                'incident_date' => $this->extractIncidentDate($description),
                'location' => $this->extractLocation($description),
                'description' => $this->extractDescription($description),
                'declared_at' => $row->created_at !== null
                    ? Carbon::parse((string) $row->created_at, $timezone)->toIso8601String()
                    : null,
                'attachments' => $attachments,
                'attachments_count' => count($attachments),
            ];
        }

        return $claims;
    }

    /** @return array<int, array{name: string, field_id: int, view_url: string|null}> */
    private function attachmentsFor(
        Connection $database,
        string $connection,
        string $environment,
        int $clientId,
        int $leadId,
        int $claimId,
    ): array {
        if (! Schema::connection($connection)->hasTable('fields')
            || ! Schema::connection($connection)->hasTable('field_lead')) {
            return [];
        }

        $rows = $database->table('field_lead as fl')
            ->join('fields as f', 'f.id', '=', 'fl.field_id')
            ->where('fl.lead_id', $leadId)
            ->where('f.type', 'file')
            ->where('f.name', 'like', 'sinistre_'.$claimId.'_%')
            ->whereNotNull('fl.value')
            ->where('fl.value', '!=', '')
            ->orderBy('f.id')
            ->get(['f.id as field_id', 'f.name as field_name', 'f.label as field_label', 'fl.value']);

        $attachments = [];
        foreach ($rows as $row) {
            $name = trim((string) ($row->field_label ?? ''));
            if ($name === '') {
                $name = 'Pièce justificative';
            }

            $viewUrl = null;
            if ($this->relativeStoragePath((string) $row->value) !== null) {
                $viewUrl = URL::temporarySignedRoute(
                    'documents.view',
                    now()->addMinutes(10),
                    [
                        'environment' => $environment,
                        'client' => $clientId,
                        'lead' => $leadId,
                        'field' => (int) $row->field_id,
                    ],
                );
            }

            $attachments[] = [
                'name' => $name,
                'field_id' => (int) $row->field_id,
                'view_url' => $viewUrl,
            ];
        }

        return $attachments;
    }

    private function findClaim(
        Connection $database,
        string $connection,
        string $environment,
        int $clientId,
        int $claimId,
        array $contracts,
    ): ?array {
        $types = $this->claimTypesForContext($database);
        $claims = $this->claimsForContext(
            $database,
            $connection,
            $environment,
            $clientId,
            array_column($types, 'id'),
            $contracts,
        );

        foreach ($claims as $claim) {
            if ($claim['id'] === $claimId) {
                return $claim;
            }
        }

        return null;
    }

    private function newStatusId(Connection $database): ?int
    {
        if (! Schema::connection($database->getName())->hasTable('reclamation_statuses')) {
            return null;
        }

        $fallback = null;
        foreach ($database->table('reclamation_statuses')->orderBy('id')->get(['id', 'name']) as $status) {
            $normalized = $this->normalize((string) $status->name);
            if ($fallback === null) {
                $fallback = (int) $status->id;
            }
            if ($normalized === 'nouvelle') {
                return (int) $status->id;
            }
        }

        return $fallback;
    }

    private function newReference(Connection $database, string $timezone): string
    {
        if (! Schema::connection($database->getName())->hasTable('reclamations')) {
            return 'SIN-'.now($timezone)->format('Ymd').'-'.Str::upper(Str::random(5));
        }

        do {
            $reference = 'SIN-'.now($timezone)->format('Ymd').'-'.Str::upper(Str::random(5));
        } while (
            $database->table('reclamations')
                ->where('refrence_dossier', $reference)
                ->exists()
        );

        return $reference;
    }

    private function statusCategory(string $statusName): string
    {
        $normalized = $this->normalize($statusName);

        if (str_contains($normalized, 'clotur')
            || str_contains($normalized, 'ferme')
            || str_contains($normalized, 'annul')
            || str_contains($normalized, 'archive')) {
            return 'closed';
        }

        if (str_contains($normalized, 'attente')
            || str_contains($normalized, 'attent')
            || str_contains($normalized, 'reponse')) {
            return 'waiting';
        }

        return 'progress';
    }

    /** @param array<int, array<string, mixed>> $claims */
    private function metaFor(array $claims, bool $connected): array
    {
        $stats = ['progress' => 0, 'waiting' => 0, 'closed' => 0];
        foreach ($claims as $claim) {
            $category = (string) ($claim['status_category'] ?? 'progress');
            if (isset($stats[$category])) {
                $stats[$category]++;
            }
        }

        return [
            'crm_connected' => $connected,
            'total' => count($claims),
            'in_progress' => $stats['progress'],
            'waiting' => $stats['waiting'],
            'closed' => $stats['closed'],
        ];
    }

    private function extractIncidentDate(string $description): ?string
    {
        if (preg_match('/Date du sinistre\s*:\s*(\d{4}-\d{2}-\d{2})/iu', $description, $matches)) {
            return $matches[1];
        }

        return null;
    }

    private function extractLocation(string $description): ?string
    {
        if (preg_match('/Lieu du sinistre\s*:\s*(.+)/iu', $description, $matches)) {
            return trim($matches[1]);
        }

        return null;
    }

    private function extractDescription(string $description): string
    {
        if (preg_match('/Description du sinistre\s*:\s*(.*)$/isu', $description, $matches)) {
            return trim($matches[1]);
        }

        return trim($description);
    }

    private function normalize(string $value): string
    {
        return Str::lower(Str::ascii(trim($value)));
    }

    private function relativeStoragePath(string $value): ?string
    {
        $path = parse_url($value, PHP_URL_PATH);
        $path = is_string($path) && $path !== '' ? $path : $value;
        $path = str_replace('\\', '/', $path);

        if (str_starts_with($path, '/storage/')) {
            $path = substr($path, strlen('/storage/'));
        } elseif (str_starts_with($path, 'storage/')) {
            $path = substr($path, strlen('storage/'));
        } elseif (str_starts_with($path, '/')) {
            return null;
        }

        $path = ltrim($path, '/');
        if ($path === ''
            || str_contains($path, '..')
            || str_contains($path, "\0")
            || str_contains($path, '\\')) {
            return null;
        }

        return $path;
    }

    private function diskName(string $environment): string
    {
        return 'crm_documents_'.$environment;
    }
}
