<?php

namespace App\Services\Crm;

use App\Models\PaymentCustomerLink;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use InvalidArgumentException;

class CrmAdvisorContactService
{
    private const TIME_SLOTS = [
        '09:00 – 12:00',
        '12:00 – 14:00',
        '14:00 – 17:00',
        '17:00 – 19:00',
    ];

    /** @return array<string, string>|null */
    public function advisorFor(PaymentCustomerLink $link): ?array
    {
        [$connection, $client] = $this->clientFor($link);
        if (! $client || ! $client->user_id) {
            return null;
        }

        $columns = ['id', 'name', 'email', 'phone', 'is_active'];
        if (Schema::connection('crm_auth')->hasColumn('users', 'whatsapp')) {
            $columns[] = 'whatsapp';
        }

        $advisor = DB::connection('crm_auth')
            ->table('users')
            ->select($columns)
            ->where('id', $client->user_id)
            ->first();

        if (! $advisor || ! (bool) $advisor->is_active) {
            return null;
        }

        return [
            'full_name' => trim((string) $advisor->name),
            'email' => trim((string) $advisor->email),
            'phone' => trim((string) ($advisor->phone ?? '')),
            'whatsapp' => trim((string) ($advisor->whatsapp ?? '')),
            'environment' => (string) $link->crm_environment,
        ];
    }

    public function createCallback(
        PaymentCustomerLink $link,
        string $requestedDate,
        string $timeSlot,
    ): int {
        if (! in_array($timeSlot, self::TIME_SLOTS, true)) {
            throw new InvalidArgumentException('Créneau de rappel invalide.');
        }

        [$connection, $client] = $this->clientFor($link);
        if (! $client || ! $client->user_id) {
            throw new InvalidArgumentException('Aucun conseiller CRM actif n’est associé.');
        }

        $advisor = DB::connection('crm_auth')
            ->table('users')
            ->select(['id', 'name', 'is_active'])
            ->where('id', $client->user_id)
            ->first();
        if (! $advisor || ! (bool) $advisor->is_active) {
            throw new InvalidArgumentException('Aucun conseiller CRM actif n’est associé.');
        }

        [$startTime, $endTime] = explode(' – ', $timeSlot, 2);
        $timezone = (string) config("crm.environments.{$link->crm_environment}.timezone");
        $start = CarbonImmutable::createFromFormat(
            'Y-m-d H:i',
            "$requestedDate $startTime",
            $timezone,
        );
        $end = CarbonImmutable::createFromFormat(
            'Y-m-d H:i',
            "$requestedDate $endTime",
            $timezone,
        );
        if ($start->isPast()) {
            throw new InvalidArgumentException('Le créneau choisi est déjà passé.');
        }

        $regionDb = DB::connection($connection);
        $leadId = $regionDb->table('leads')
            ->where('client_id', $client->id)
            ->where('agent_id', $advisor->id)
            ->orderByDesc('created_at')
            ->value('id');

        $clientName = trim(implode(' ', array_filter([
            (string) ($client->prenom ?? ''),
            (string) ($client->name ?? ''),
        ])));
        $title = $clientName === ''
            ? 'Rappel client demandé via Carrez Connect'
            : "Rappel client demandé — $clientName";

        return $regionDb->transaction(function () use (
            $regionDb,
            $title,
            $start,
            $end,
            $advisor,
            $leadId,
        ): int {
            return (int) $regionDb->table('events')->insertGetId([
                'title' => $title,
                'start_date' => $start->format('Y-m-d H:i:s'),
                'end_date' => $end->format('Y-m-d H:i:s'),
                'user_id' => $advisor->id,
                'lead_id' => $leadId,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        });
    }

    /** @return array{string, object|null} */
    private function clientFor(PaymentCustomerLink $link): array
    {
        $environment = (string) $link->crm_environment;
        $connection = config("crm.environments.$environment.connection");
        if (! is_string($connection) || $connection === '') {
            throw new InvalidArgumentException('Environnement CRM invalide.');
        }

        $clientQuery = DB::connection($connection)
            ->table('clients')
            ->where('id', $link->crm_customer_reference);

        if (Schema::connection($connection)->hasColumn('clients', 'deleted_at')) {
            $clientQuery->whereNull('deleted_at');
        }

        return [
            $connection,
            $clientQuery->first(['id', 'name', 'prenom', 'user_id']),
        ];
    }
}
