<?php

namespace App\Services\Crm;

use App\Models\PaymentCustomerLink;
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

class CrmDocumentService
{
    private const CLOSED_STATUS_IDS = [46, 77, 78, 79, 80, 81, 83, 84, 85, 86, 87];

    private const MOBILE_TYPES = [
        'Contrat' => ['slug' => 'contrat', 'label' => 'Contrat'],
        'Quittance' => ['slug' => 'quittance', 'label' => 'Quittance'],
        'Attestation' => ['slug' => 'attestation', 'label' => 'Attestation'],
        'Autre' => ['slug' => 'autre', 'label' => 'Autre'],
    ];

    public function trustedLink(?PaymentCustomerLink $link): bool
    {
        return $link !== null
            && in_array($link->source, ['crm', 'carrez_pay_manager'], true)
            && is_string($link->crm_environment)
            && in_array($link->crm_environment, ['maroc', 'france'], true)
            && trim((string) $link->crm_customer_reference) !== '';
    }

    /** @return array<int, array<string, mixed>> */
    public function documentsFor(PaymentCustomerLink $link): array
    {
        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);

        $query = $database->table('leads as l')
            ->join('field_lead as fl', 'fl.lead_id', '=', 'l.id')
            ->join('fields as f', 'f.id', '=', 'fl.field_id')
            ->where('l.client_id', $client->id)
            ->where('f.type', 'file')
            ->whereNotNull('fl.value')
            ->where('fl.value', '!=', '');

        if (Schema::connection($connection)->hasColumn('leads', 'status_id')) {
            $query->whereNotIn('l.status_id', self::CLOSED_STATUS_IDS);
        }

        $rows = $query->orderByRaw('COALESCE(fl.updated_at, fl.created_at, l.updated_at, l.created_at) DESC')
            ->orderByDesc('l.id')
            ->orderByDesc('f.id')
            ->get([
                'l.id as lead_id',
                'l.updated_at as lead_updated_at',
                'f.id as field_id',
                'f.name as field_name',
                'f.label as field_label',
                'fl.value as file_url',
                'fl.updated_at as pivot_updated_at',
                'fl.created_at as pivot_created_at',
            ]);

        $documents = [];
        $seen = [];

        foreach ($rows as $row) {
            $key = $row->lead_id.':'.$row->field_id;
            if (isset($seen[$key])) {
                continue;
            }
            $seen[$key] = true;

            $relativePath = $this->relativeStoragePath((string) $row->file_url);
            $document = $this->documentFromRow(
                $environment,
                $client->id,
                $row,
                $relativePath,
            );
            if ($document !== null) {
                $documents[] = $document;
            }
        }

        return $documents;
    }

    /** @return array<string, mixed> */
    public function upload(
        PaymentCustomerLink $link,
        string $type,
        UploadedFile $file,
    ): array {
        if (! array_key_exists($type, self::MOBILE_TYPES)) {
            throw new InvalidArgumentException('Type de document invalide.');
        }

        [$environment, $connection, $client] = $this->contextFor($link);
        $database = DB::connection($connection);

        $lead = $this->latestActiveLead($database, $connection, (int) $client->id);
        if (! $lead || ! $lead->form_id) {
            throw new InvalidArgumentException('Aucun dossier CRM actif n’est associé à ce client.');
        }

        $form = $database->table('forms')
            ->where('id', $lead->form_id)
            ->first(['id', 'name']);

        $fieldName = self::MOBILE_TYPES[$type]['slug'];
        $fieldLabel = self::MOBILE_TYPES[$type]['label'];
        $field = $database->table('fields')
            ->where('form_id', $lead->form_id)
            ->where('type', 'file')
            ->where('name', $fieldName)
            ->first(['id', 'name', 'label']);

        $extension = strtolower($file->getClientOriginalExtension());
        if (! in_array($extension, ['pdf', 'jpg', 'jpeg', 'png'], true)) {
            throw new InvalidArgumentException('Le document doit être un fichier PDF, JPG ou PNG.');
        }

        $diskName = $this->diskName($environment);
        $disk = Storage::disk($diskName);
        $formFolder = Str::slug((string) ($form->name ?? 'documents')) ?: 'documents';
        $directory = "documents/{$formFolder}/{$fieldName}";
        $originalName = pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME);
        $baseName = Str::limit(Str::slug($originalName) ?: $fieldName, 80, '');
        $fileName = $baseName.'_'.$lead->id.'_'.Str::lower(Str::random(8)).'.'.$extension;
        $relativePath = $directory.'/'.$fileName;

        $storedPath = $disk->putFileAs($directory, $file, $fileName);
        if ($storedPath === false) {
            throw new RuntimeException('Le document n’a pas pu être enregistré.');
        }

        try {
            $fieldId = $database->transaction(function () use (
                $database,
                $lead,
                $field,
                $fieldName,
                $fieldLabel,
                $relativePath,
            ): int {
                if ($field) {
                    $fieldId = (int) $field->id;
                } else {
                    $now = now();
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
                }

                $url = '/storage/'.$relativePath;
                $now = now();
                $pivot = $database->table('field_lead')
                    ->where('lead_id', $lead->id)
                    ->where('field_id', $fieldId)
                    ->orderBy('id')
                    ->first(['id']);

                if ($pivot) {
                    $update = [
                        'value' => $url,
                        'updated_at' => $now,
                    ];
                    if (Schema::connection($database->getName())->hasColumn('field_lead', 'received')) {
                        $update['received'] = true;
                    }
                    if (Schema::connection($database->getName())->hasColumn('field_lead', 'received_at')) {
                        $update['received_at'] = $now;
                    }
                    $database->table('field_lead')
                        ->where('id', $pivot->id)
                        ->update($update);
                } else {
                    $insert = [
                        'lead_id' => $lead->id,
                        'field_id' => $fieldId,
                        'value' => $url,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ];
                    if (Schema::connection($database->getName())->hasColumn('field_lead', 'received')) {
                        $insert['received'] = true;
                    }
                    if (Schema::connection($database->getName())->hasColumn('field_lead', 'received_at')) {
                        $insert['received_at'] = $now;
                    }
                    $database->table('field_lead')->insert($insert);
                }

                return $fieldId;
            });
        } catch (Throwable $exception) {
            $disk->delete($storedPath);
            throw $exception;
        }

        $document = $this->findDocument(
            $environment,
            (int) $client->id,
            (int) $lead->id,
            $fieldId,
        );
        if ($document === null) {
            throw new RuntimeException('Le document déposé est introuvable.');
        }

        return $document;
    }

    /** @return array<string, mixed>|null */
    public function documentForLink(
        PaymentCustomerLink $link,
        int $leadId,
        int $fieldId,
    ): ?array {
        [$environment, , $client] = $this->contextFor($link);

        return $this->findDocument($environment, (int) $client->id, $leadId, $fieldId);
    }

    /** @return array<string, mixed>|null */
    public function documentForEnvironment(
        string $environment,
        int $clientId,
        int $leadId,
        int $fieldId,
    ): ?array {
        if (! in_array($environment, ['maroc', 'france'], true)) {
            return null;
        }

        return $this->findDocument($environment, $clientId, $leadId, $fieldId);
    }

    /** @param array<string, mixed> $document */
    public function toResource(array $document): array
    {
        $isAvailable = ($document['relative_path'] ?? null) !== null
            && Storage::disk($this->diskName((string) $document['environment']))
                ->exists((string) $document['relative_path']);

        return [
            'id' => $document['lead_id'].':'.$document['field_id'],
            'lead_id' => $document['lead_id'],
            'field_id' => $document['field_id'],
            'name' => $document['name'],
            'type' => $document['type'],
            'reference' => $document['reference'],
            'added_at' => $document['added_at'],
            'size' => $document['size'],
            'mime_type' => $document['mime_type'],
            'download_name' => $document['download_name'],
            'download_available' => $isAvailable,
            'view_url' => $isAvailable
                ? URL::temporarySignedRoute(
                    'documents.view',
                    now()->addMinutes(10),
                    [
                        'environment' => $document['environment'],
                        'client' => $document['client_id'],
                        'lead' => $document['lead_id'],
                        'field' => $document['field_id'],
                    ],
                )
                : null,
        ];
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

        $client = $query->first(['id', 'name', 'prenom']);
        if (! $client) {
            throw new InvalidArgumentException('Client CRM introuvable.');
        }

        return [$environment, $connection, $client];
    }

    private function latestActiveLead(
        \Illuminate\Database\Connection $database,
        string $connection,
        int $clientId,
    ): ?object {
        $query = $database->table('leads')
            ->where('client_id', $clientId);

        if (Schema::connection($connection)->hasColumn('leads', 'status_id')) {
            $query->whereNotIn('status_id', self::CLOSED_STATUS_IDS);
        }

        return $query->orderByRaw('COALESCE(updated_at, created_at) DESC')
            ->orderByDesc('id')
            ->first(['id', 'form_id']);
    }

    /** @return array<string, mixed>|null */
    private function findDocument(
        string $environment,
        int $clientId,
        int $leadId,
        int $fieldId,
    ): ?array {
        $connection = config("crm.environments.$environment.connection");
        if (! is_string($connection) || $connection === '') {
            return null;
        }

        $database = DB::connection($connection);
        $query = $database->table('leads as l')
            ->join('field_lead as fl', 'fl.lead_id', '=', 'l.id')
            ->join('fields as f', 'f.id', '=', 'fl.field_id')
            ->where('l.id', $leadId)
            ->where('l.client_id', $clientId)
            ->where('f.id', $fieldId)
            ->where('f.type', 'file')
            ->whereNotNull('fl.value')
            ->where('fl.value', '!=', '');

        if (Schema::connection($connection)->hasColumn('leads', 'status_id')) {
            $query->whereNotIn('l.status_id', self::CLOSED_STATUS_IDS);
        }

        $row = $query->first([
            'l.id as lead_id',
            'l.updated_at as lead_updated_at',
            'f.id as field_id',
            'f.name as field_name',
            'f.label as field_label',
            'fl.value as file_url',
            'fl.updated_at as pivot_updated_at',
            'fl.created_at as pivot_created_at',
        ]);

        if (! $row) {
            return null;
        }

        return $this->documentFromRow(
            $environment,
            $clientId,
            $row,
            $this->relativeStoragePath((string) $row->file_url),
        );
    }

    /** @return array<string, mixed>|null */
    private function documentFromRow(
        string $environment,
        int $clientId,
        object $row,
        ?string $relativePath,
    ): ?array {
        if ($relativePath === null) {
            return null;
        }

        $extension = strtolower(pathinfo($relativePath, PATHINFO_EXTENSION));
        $mimeType = match ($extension) {
            'pdf' => 'application/pdf',
            'png' => 'image/png',
            'jpg', 'jpeg' => 'image/jpeg',
            default => 'application/octet-stream',
        };

        $fieldName = (string) $row->field_name;
        $fieldLabel = trim((string) ($row->field_label ?? ''));
        $name = $fieldLabel !== '' ? $fieldLabel : $fieldName;
        $sizeBytes = null;

        try {
            $disk = Storage::disk($this->diskName($environment));
            if ($disk->exists($relativePath)) {
                $sizeBytes = $disk->size($relativePath);
            }
        } catch (Throwable) {
            $sizeBytes = null;
        }

        $addedAt = $row->pivot_updated_at
            ?? $row->pivot_created_at
            ?? $row->lead_updated_at;

        return [
            'environment' => $environment,
            'client_id' => $clientId,
            'lead_id' => (int) $row->lead_id,
            'field_id' => (int) $row->field_id,
            'name' => $name,
            'type' => $this->typeForField($fieldName, $fieldLabel),
            'reference' => 'CRM-'.$row->lead_id.'-'.$row->field_id,
            'added_at' => $addedAt !== null
                ? Carbon::parse($addedAt)->toIso8601String()
                : null,
            'size' => $this->formatSize($sizeBytes),
            'mime_type' => $mimeType,
            'download_name' => basename($relativePath),
            'relative_path' => $relativePath,
        ];
    }

    private function typeForField(string $name, string $label): string
    {
        $normalized = Str::lower(Str::ascii($name.' '.$label));

        if (str_contains($normalized, 'quittance')
            || str_contains($normalized, 'facture')
            || str_contains($normalized, 'invoice')
            || str_contains($normalized, 'recu')
            || str_contains($normalized, 'receipt')
            || str_contains($normalized, 'paiement')) {
            return 'Quittance';
        }

        if (str_contains($normalized, 'attestation')) {
            return 'Attestation';
        }

        if (str_contains($normalized, 'contrat')
            || str_contains($normalized, 'devis')
            || str_contains($normalized, 'mandat')
            || str_contains($normalized, 'adhesion')
            || str_contains($normalized, 'sepa')
            || str_contains($normalized, 'convention')
            || str_contains($normalized, 'fiche')
            || str_contains($normalized, 'condition')) {
            return 'Contrat';
        }

        return 'Autre';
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

    private function formatSize(?int $bytes): string
    {
        if ($bytes === null || $bytes < 0) {
            return '—';
        }

        if ($bytes < 1024) {
            return $bytes.' o';
        }

        if ($bytes < 1024 * 1024) {
            return number_format($bytes / 1024, 0, ',', ' ').' Ko';
        }

        return number_format($bytes / (1024 * 1024), 1, ',', ' ').' Mo';
    }
}
