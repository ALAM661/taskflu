<?php

namespace App\Services;

use App\Models\User;
use Symfony\Component\Serializer\SerializerInterface;
use Webauthn\AttestationStatement\AttestationStatementSupportManager;
use Webauthn\CeremonyStep\CeremonyStepManagerFactory;
use Webauthn\Denormalizer\WebauthnSerializerFactory;

class PasskeyService
{
    private ?SerializerInterface $serializer = null;

    public function serializer(): SerializerInterface
    {
        return $this->serializer ??= (new WebauthnSerializerFactory(
            AttestationStatementSupportManager::create()
        ))->create();
    }

    public function ceremonyFactory(): CeremonyStepManagerFactory
    {
        $factory = new CeremonyStepManagerFactory();
        $factory->setAllowedOrigins($this->allowedOrigins());
        $factory->setCounterChecker(new PasskeyCounterChecker());

        return $factory;
    }

    /** @return list<string> */
    public function allowedOrigins(): array
    {
        $origins = config('bioauth.webauthn_allowed_origins', []);
        if (! is_array($origins) || $origins === []) {
            throw new \RuntimeException('WEBAUTHN_ALLOWED_ORIGINS must contain at least one browser origin.');
        }

        foreach ($origins as $origin) {
            $parts = parse_url($origin);
            $host = strtolower($parts['host'] ?? '');
            $isLocalhost = $host === 'localhost' || str_ends_with($host, '.localhost');
            if (($parts['scheme'] ?? null) !== 'https' && ! $isLocalhost) {
                throw new \RuntimeException('Passkeys require HTTPS except on localhost.');
            }
            if ($host === '' || ($host !== $this->relyingPartyId()
                && ! str_ends_with($host, '.'.$this->relyingPartyId()))) {
                throw new \RuntimeException('WEBAUTHN_RP_ID must match or be a parent domain of every allowed origin.');
            }
            if (isset($parts['user']) || isset($parts['pass']) || isset($parts['query']) || isset($parts['fragment'])
                || (isset($parts['path']) && ! in_array($parts['path'], ['', '/'], true))) {
                throw new \RuntimeException('WEBAUTHN_ALLOWED_ORIGINS must contain origins without paths or credentials.');
            }
        }

        return array_values($origins);
    }

    public function relyingPartyId(): string
    {
        $rpId = strtolower((string) config('bioauth.webauthn_rp_id'));
        if ($rpId === '' || str_contains($rpId, '://') || str_contains($rpId, ':') || filter_var($rpId, FILTER_VALIDATE_IP)) {
            throw new \RuntimeException('WEBAUTHN_RP_ID must be a DNS name, not a URL or IP address.');
        }

        return $rpId;
    }

    public function userHandle(User $user): string
    {
        $key = (string) config('app.key');
        if (str_starts_with($key, 'base64:')) {
            $key = base64_decode(substr($key, 7), true) ?: '';
        }
        if ($key === '') {
            throw new \RuntimeException('APP_KEY is required to generate stable passkey user handles.');
        }

        return hash_hmac('sha256', 'carrez-connect-passkey-user:'.$user->getKey(), $key, true);
    }
}
