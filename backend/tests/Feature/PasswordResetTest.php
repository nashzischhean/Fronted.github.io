<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    public function test_only_the_local_mailpit_setup_advertises_a_test_inbox(): void
    {
        Notification::fake();
        Http::fake(['http://127.0.0.1:8025/readyz' => Http::response('OK')]);
        config(['mail.default' => 'mailpit']);
        $user = User::factory()->create();
        $request = '/api/v1/auth/forgot-password';
        $unknown = ['email' => 'unknown@example.com'];
        $this->postJson($request, $unknown)->assertOk()->assertJsonMissingPath('delivery');
        Http::assertNothingSent();

        $this->app['env'] = 'local';
        $response = $this->postJson($request, $unknown)->assertOk()
            ->assertJsonPath('delivery', 'mailpit')->assertJsonMissingPath('token')->json();
        $this->postJson($request, ['email' => $user->email])->assertOk()->assertExactJson($response);
        $this->postJson($request, ['email' => $user->email])->assertOk()->assertExactJson($response);
        Notification::assertSentToTimes($user, ResetPassword::class, 1);

        config(['mail.default' => 'array']);
        $this->postJson($request, $unknown)->assertOk()->assertJsonMissingPath('delivery');
        Http::assertSentCount(3);
    }

    public function test_stopped_test_inbox_reports_the_same_error_before_issuing_any_code(): void
    {
        $this->app['env'] = 'local';
        config(['mail.default' => 'mailpit']);
        Http::fake(['http://127.0.0.1:8025/readyz' => Http::failedConnection()]);
        Notification::fake();
        $user = User::factory()->create();
        $request = '/api/v1/auth/forgot-password';
        $error = $this->postJson($request, ['email' => 'unknown@example.com'])
            ->assertServiceUnavailable()->assertSeeText('Start JobConnect inbox.cmd')->json();
        $this->postJson($request, ['email' => $user->email])
            ->assertServiceUnavailable()->assertExactJson($error);
        Notification::assertNothingSent();
        $this->assertDatabaseCount('password_reset_tokens', 0);
    }

    public function test_reset_code_is_private_single_use_and_revokes_old_sessions(): void
    {
        config(['mail.default' => 'array']);
        $outbox = Mail::mailer()->getSymfonyTransport()->messages();
        $user = User::factory()->create(['password' => 'oldPassword']);
        $user->createToken('mobile');
        $user->createToken('desktop');
        $email = ['email' => $user->email];
        $request = '/api/v1/auth/forgot-password';
        $reset = '/api/v1/auth/reset-password';

        $unknown = $this->postJson($request, ['email' => 'unknown@example.com'])->assertOk()->json();
        $this->assertCount(0, $outbox);
        $this->postJson($request, $email)->assertOk()->assertExactJson($unknown)->assertJsonMissingPath('token');
        $this->postJson($request, $email)->assertOk()->assertExactJson($unknown);
        $this->assertCount(1, $outbox);
        $message = $outbox->first()->getOriginalMessage();
        $this->assertSame($user->email, $message->getTo()[0]->getAddress());
        $this->assertSame(1, preg_match('/\b[a-f0-9]{64}\b/', $message->getTextBody(), $matches));
        $this->assertStringContainsString($matches[0], $message->getHtmlBody());

        $payload = $email + [
            'token' => $matches[0],
            'password' => 'newPassword',
            'password_confirmation' => 'newPassword',
        ];
        $this->postJson($reset, ['token' => 'wrong'] + $payload)->assertUnprocessable();
        $this->postJson($reset, ['password_confirmation' => 'mismatch'] + $payload)
            ->assertJsonValidationErrors('password');
        $this->assertSame(2, $user->tokens()->count());
        $this->postJson($reset, $payload)->assertOk();
        $this->assertSame(0, $user->tokens()->count());
        $this->postJson($reset, $payload)->assertUnprocessable();
        $this->postJson('/api/v1/auth/login', $email + ['password' => 'oldPassword'])->assertUnauthorized();
        $this->postJson('/api/v1/auth/login', $email + ['password' => 'newPassword'])->assertOk();
    }

    public function test_expired_code_cannot_change_a_password(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $this->postJson('/api/v1/auth/forgot-password', ['email' => $user->email])->assertOk();
        $token = Notification::sent($user, ResetPassword::class)->first()->token;
        $this->travel(61)->minutes();
        $this->postJson('/api/v1/auth/reset-password', [
            'email' => $user->email,
            'token' => $token,
            'password' => 'newPassword',
            'password_confirmation' => 'newPassword',
        ])->assertUnprocessable();
        $this->assertSame($user->password, $user->fresh()->password);
    }
}
