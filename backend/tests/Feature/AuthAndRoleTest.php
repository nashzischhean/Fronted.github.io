<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Message;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AuthAndRoleTest extends TestCase
{
    use RefreshDatabase;

    public function test_job_seeker_can_register_login_and_logout(): void
    {
        $registerResponse = $this->postJson('/api/v1/auth/register', [
            'name' => 'Sophea Lim',
            'email' => 'sophea@example.kh',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'role' => 'job_seeker',
            'phone' => '+85512345678',
        ]);

        $registerResponse->assertCreated()
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'role', 'seeker_profile']])
            ->assertJsonPath('user.seeker_profile.phone', '+85512345678');

        $loginResponse = $this->postJson('/api/v1/auth/login', [
            'email' => 'sophea@example.kh',
            'password' => 'password123',
        ]);

        $loginResponse->assertOk()->assertJsonPath('user.role', 'job_seeker');

        $token = $loginResponse->json('token');

        $this->withToken($token)
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('user.email', 'sophea@example.kh');

        $this->withToken($token)
            ->postJson('/api/v1/auth/logout')
            ->assertOk();
    }

    public function test_public_registration_cannot_assign_admin_role(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Fake Admin',
            'email' => 'fakeadmin@example.kh',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'role' => 'admin',
        ])->assertUnprocessable();
    }

    public function test_role_middleware_blocks_cross_role_access_and_suspended_users(): void
    {
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER, 'status' => User::STATUS_ACTIVE]);

        $this->actingAs($seeker)
            ->getJson('/api/v1/employer/jobs')
            ->assertForbidden();

        $this->actingAs($seeker)
            ->getJson('/api/v1/admin/stats')
            ->assertForbidden();

        $suspended = User::factory()->create(['role' => User::ROLE_JOB_SEEKER, 'status' => User::STATUS_SUSPENDED]);

        $this->postJson('/api/v1/auth/login', [
            'email' => $suspended->email,
            'password' => 'password',
        ])->assertForbidden();
    }

    public function test_employer_can_register_without_company_name_and_seeker_can_update_profile(): void
    {
        Storage::fake('public');
        $category = Category::create([
            'name' => 'Design',
            'slug' => 'design',
        ]);

        $employerRes = $this->postJson('/api/v1/auth/register', [
            'name' => 'Sokha Dara',
            'email' => 'sokha@company.kh',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'role' => 'employer',
        ])->assertCreated();

        $employerRes->assertJsonPath('user.company.name', 'Sokha Dara Company');

        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        $this->actingAs($seeker)->putJson('/api/v1/seeker/profile', [
            'name' => 'Sophea Updated',
            'phone' => '+85512345678',
            'location' => 'Phnom Penh',
            'gender' => 'female',
            'birth_year' => 2005,
            'telegram' => '@sophea',
            'preferred_categories' => [$category->id],
            'headline' => 'Flutter Developer',
            'skills' => ['Flutter', 'Dart', 'Laravel'],
            'experience_years' => 2,
        ])->assertOk()
            ->assertJsonPath('user.name', 'Sophea Updated')
            ->assertJsonPath('profile.location', 'Phnom Penh')
            ->assertJsonPath('profile.gender', 'female')
            ->assertJsonPath('profile.birth_year', 2005)
            ->assertJsonPath('profile.telegram', '@sophea')
            ->assertJsonPath('profile.preferred_categories.0', $category->id);

        $png1x1 = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
        $avatar = UploadedFile::fake()->createWithContent('avatar.png', $png1x1);
        $avatarResponse = $this->actingAs($seeker)->post('/api/v1/seeker/profile/avatar', [
            'avatar' => $avatar,
        ], ['Accept' => 'application/json'])->assertOk()
            ->assertJsonPath('user.id', $seeker->id);
        self::assertIsString($avatarResponse->json('profile.avatar_url'));
    }

    public function test_all_account_roles_can_upload_and_replace_profile_photos(): void
    {
        Storage::fake('public');
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

        foreach ([User::ROLE_JOB_SEEKER, User::ROLE_EMPLOYER, User::ROLE_ADMIN] as $role) {
            $user = User::factory()->create(['role' => $role]);

            $firstUpload = $this->actingAs($user)->post('/api/v1/profile/avatar', [
                'avatar' => UploadedFile::fake()->createWithContent('avatar.png', $png),
            ], ['Accept' => 'application/json'])->assertOk()
                ->assertJsonPath('user.id', $user->id);
            self::assertIsString($firstUpload->json('user.avatar_url'));

            $firstPath = $user->fresh()->avatar_path;
            Storage::disk('public')->assertExists($firstPath);
            self::assertSame(
                route('profile-images.show', [
                    'filename' => basename($firstPath),
                ]),
                $firstUpload->json('user.avatar_url'),
            );
            $this->withHeader('Origin', 'http://localhost:52737')
                ->get('/api/v1/profile-images/'.basename($firstPath))
                ->assertOk()
                ->assertHeader('content-type', 'image/png')
                ->assertHeader('access-control-allow-origin', '*');

            $secondUpload = $this->post('/api/v1/profile/avatar', [
                'avatar' => UploadedFile::fake()->createWithContent('avatar.png', $png),
            ], ['Accept' => 'application/json'])->assertOk();

            $secondPath = $user->fresh()->avatar_path;
            Storage::disk('public')->assertExists($secondPath);
            if ($firstPath !== $secondPath) {
                Storage::disk('public')->assertMissing($firstPath);
            }

            if ($role === User::ROLE_JOB_SEEKER) {
                self::assertIsString($secondUpload->json('profile.avatar_url'));
                self::assertSame(
                    $secondPath,
                    $user->seekerProfile()->value('avatar_path'),
                );
            } else {
                self::assertNull($secondUpload->json('profile'));
            }

            $this->getJson('/api/v1/auth/me')
                ->assertOk()
                ->assertJsonPath('user.avatar_url', $user->fresh()->avatar_url);
        }
    }

    public function test_conversation_participants_include_their_profile_photo_url(): void
    {
        Storage::fake('public');
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $avatarPath = 'avatars/employer.png';
        Storage::disk('public')->put($avatarPath, 'profile image');
        $employer->update(['avatar_path' => $avatarPath]);
        Message::create([
            'sender_id' => $seeker->id,
            'receiver_id' => $employer->id,
            'body' => 'Hello',
        ]);

        $this->actingAs($seeker)
            ->getJson('/api/v1/messages/conversations')
            ->assertOk()
            ->assertJsonPath(
                'data.0.user.avatar_url',
                route('profile-images.show', ['filename' => 'employer.png']),
            );
    }

    public function test_seeker_profile_rejects_invalid_personal_information(): void
    {
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        $this->actingAs($seeker)
            ->putJson('/api/v1/seeker/profile', [
                'gender' => 'invalid',
                'birth_year' => now()->year + 1,
                'preferred_categories' => [999999],
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'gender',
                'birth_year',
                'preferred_categories.0',
            ]);
    }
}
