<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class FaceAuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_mobile_registration_and_login_issue_a_sanctum_bearer_token(): void
    {
        $this->postJson('/api/register', [
            'first_name' => 'Camille',
            'last_name' => 'Martin',
            'email' => 'camille@example.fr',
            'password' => 'a-very-safe-password',
            'password_confirmation' => 'a-very-safe-password',
        ])->assertCreated();

        $login = $this->postJson('/api/login', [
            'email' => 'camille@example.fr',
            'password' => 'a-very-safe-password',
        ])->assertOk()->assertJsonStructure(['token', 'user' => ['email', 'first_name', 'last_name']]);

        $this->withToken($login->json('token'))
            ->getJson('/api/user')
            ->assertOk()
            ->assertJsonPath('user.email', 'camille@example.fr');
    }

    public function test_enrollment_stores_only_an_encrypted_embedding_and_test_mode_never_issues_a_token(): void
    {
        config([
            'bioauth.face_login_enabled' => false,
            'bioauth.face_match_threshold' => 0.363,
        ]);

        Http::fake([
            'http://127.0.0.1:8016/analyze' => Http::response([
                'ok' => true,
                'liveness' => true,
                'embedding' => [1.0, 0.0],
                'metrics' => ['frames_valid' => 12, 'purpose' => 'enroll'],
                'reason' => 'OK',
            ]),
        ]);

        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum');
        $frames = array_fill(0, 10, base64_encode('original-frame'));

        $this->postJson('/api/face/enroll', ['frames' => $frames])
            ->assertOk()
            ->assertJsonPath('enabled', true);

        $this->assertDatabaseHas('face_credentials', ['user_id' => $user->id]);
        $stored = $user->fresh()->faceCredential->encrypted_data;
        $this->assertStringNotContainsString('[1,0]', $stored);
        $this->assertEquals([1.0, 0.0], $user->fresh()->faceCredential->embedding());
        $this->assertSame(['id', 'user_id', 'encrypted_data', 'last_used_at', 'created_at', 'updated_at'], Schema::getColumnListing('face_credentials'));

        $this->postJson('/api/face/verify', [
            'email' => $user->email,
            'frames' => $frames,
        ])->assertOk()
            ->assertJsonPath('verified', true)
            ->assertJsonPath('login_enabled', false)
            ->assertJsonMissingPath('token');
    }
}
