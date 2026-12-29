<?php

namespace App\Services;

use Webauthn\Counter\CounterChecker;
use Webauthn\CredentialRecord;
use Webauthn\Exception\CounterException;

/** Allows synced passkeys whose authenticators report a permanent zero counter. */
class PasskeyCounterChecker implements CounterChecker
{
    public function check(CredentialRecord $credentialRecord, int $currentCounter): void
    {
        if ($credentialRecord->counter === 0 && $currentCounter === 0) {
            return;
        }

        if ($currentCounter <= $credentialRecord->counter) {
            throw CounterException::create(
                $currentCounter,
                $credentialRecord->counter,
                'The authenticator counter did not increase.'
            );
        }
    }
}
