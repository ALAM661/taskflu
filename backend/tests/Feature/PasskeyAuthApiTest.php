<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PasskeyAuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_options_require_an_authenticated_account_and_password_reauthentication(): void
    {
        $this->postJson('/api/passkeys/register/options', ['password' => 'a-very-safe-password'])
            ->assertUnauthorized();

        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/passkeys/register/options', ['password' => 'incorrect-password'])
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Mot de passe incorrect.');

        $this->assertDatabaseCount('passkey_ceremonies', 0);
    }

    public function test_registration_options_are_discoverable_and_require_user_verification(): void
    {
        $user = User::factory()->create();

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/passkeys/register/options', ['password' => 'password']);

        $response->assertOk()
            ->assertJsonPath('options.rp.id', 'localhost')
            ->assertJsonPath('options.authenticatorSelection.residentKey', 'required')
            ->assertJsonPath('options.authenticatorSelection.userVerification', 'required')
            ->assertJsonPath('options.attestation', 'none');

        $this->assertSame(43, strlen($response->json('options.challenge')));
        $this->assertDatabaseHas('passkey_ceremonies', [
            'id' => $response->json('ceremony_id'),
            'purpose' => 'registration',
            'user_id' => $user->id,
        ]);
    }

    public function test_login_options_are_usernameless_and_ceremonies_are_single_use(): void
    {
        $response = $this->postJson('/api/passkeys/auth/options', []);

        $response->assertOk()
            ->assertJsonPath('options.rpId', 'localhost')
            ->assertJsonPath('options.userVerification', 'required')
            ->assertJsonPath('options.allowCredentials', []);

        $payload = [
            'ceremony_id' => $response->json('ceremony_id'),
            'credential' => [
                'id' => 'Y3JlZGVudGlhbA',
                'rawId' => 'Y3JlZGVudGlhbA',
                'type' => 'public-key',
                'response' => ['clientDataJSON' => 'e30'],
            ],
        ];

        $this->postJson('/api/passkeys/auth/complete', $payload)->assertUnprocessable();
        $this->assertDatabaseMissing('passkey_ceremonies', [
            'id' => $response->json('ceremony_id'),
        ]);
        $this->postJson('/api/passkeys/auth/complete', $payload)->assertUnprocessable();
    }

    public function test_passkey_listing_and_revocation_are_scoped_to_the_current_account(): void
    {
        $user = User::factory()->create();
        $otherUser = User::factory()->create();
        $passkey = $user->passkeyCredentials()->create([
            'credential_hash' => hash('sha256', 'credential-id'),
            'credential_data' => 'encrypted-test-data',
            'name' => 'Laptop',
        ]);

        $this->actingAs($otherUser, 'sanctum')
            ->getJson('/api/passkeys')
            ->assertOk()
            ->assertJsonPath('passkeys', []);

        $this->actingAs($otherUser, 'sanctum')
            ->deleteJson('/api/passkeys/'.$passkey->id)
            ->assertNotFound();
        $this->assertDatabaseHas('passkey_credentials', ['id' => $passkey->id]);

        $this->actingAs($user, 'sanctum')
            ->deleteJson('/api/passkeys/'.$passkey->id)
            ->assertOk()
            ->assertJsonPath('deleted', true);
        $this->assertDatabaseMissing('passkey_credentials', ['id' => $passkey->id]);
    }
}
