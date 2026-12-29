<?php

namespace App\Console\Commands;

use App\Models\PaymentCustomerLink;
use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class LinkMobileCrmClient extends Command
{
    protected $signature = 'crm:link-mobile-client {mobileUserId} {crmClientId} {environment : maroc|france}';

    protected $description = 'Lie localement un compte mobile à un client CRM vérifié.';

    public function handle(): int
    {
        if (! app()->environment('local')) {
            $this->error('Cette commande de provisionnement est réservée à l’environnement local.');

            return self::FAILURE;
        }

        $mobileUserId = filter_var($this->argument('mobileUserId'), FILTER_VALIDATE_INT);
        $crmClientId = trim((string) $this->argument('crmClientId'));
        $environment = (string) $this->argument('environment');
        $connection = config("crm.environments.$environment.connection");

        if (! $mobileUserId || ! ctype_digit($crmClientId) || ! is_string($connection)) {
            $this->error('Compte, référence CRM ou environnement invalide.');

            return self::FAILURE;
        }

        if (! User::query()->whereKey($mobileUserId)->exists()) {
            $this->error('Compte mobile introuvable.');

            return self::FAILURE;
        }

        try {
            $client = DB::connection($connection)
                ->table('clients')
                ->where('id', $crmClientId)
                ->whereNull('deleted_at')
                ->first(['id', 'user_id']);

            if (! $client || ! $client->user_id) {
                $this->error('Client CRM introuvable ou sans conseiller affecté.');

                return self::FAILURE;
            }

            $activeAdvisor = DB::connection('crm_auth')
                ->table('users')
                ->where('id', $client->user_id)
                ->where('id', $client->user_id)
                ->where('is_active', true)
                ->exists();

            if (! $activeAdvisor) {
                $this->error('Le conseiller CRM affecté n’est pas actif.');

                return self::FAILURE;
            }

            PaymentCustomerLink::query()->updateOrCreate(
                ['user_id' => $mobileUserId],
                [
                    'crm_customer_reference' => (string) $client->id,
                    'crm_environment' => $environment,
                    'source' => 'crm',
                ],
            );
        } catch (\Throwable $exception) {
            report($exception);
            $this->error('Le lien local n’a pas pu être établi. Vérifiez la connexion CRM locale.');

            return self::FAILURE;
        }

        $this->info("Compte mobile $mobileUserId relié au client $crmClientId ($environment).");

        return self::SUCCESS;
    }
}
