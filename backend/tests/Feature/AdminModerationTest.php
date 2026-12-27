<?php

namespace Tests\Feature;

use App\Models\Company;
use App\Models\JobListing;
use App\Models\Report;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminModerationTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_search_reports_by_reason_and_reporter(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $reporter = User::factory()->create([
            'role' => User::ROLE_JOB_SEEKER,
            'name' => 'Sokha Chan',
        ]);
        $otherReporter = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        Report::create([
            'reporter_id' => $reporter->id,
            'reportable_type' => 'job',
            'reportable_id' => 101,
            'reason' => 'Misleading salary range',
            'description' => 'The posted compensation is inaccurate.',
        ]);
        Report::create([
            'reporter_id' => $otherReporter->id,
            'reportable_type' => 'job',
            'reportable_id' => 102,
            'reason' => 'Expired listing',
        ]);

        $this->actingAs($admin)->getJson('/api/v1/admin/reports?q=salary')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.reason', 'Misleading salary range');

        $this->actingAs($admin)->getJson('/api/v1/admin/reports?q=Sokha')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.reporter.name', 'Sokha Chan');
    }

    public function test_admin_list_filters_validate_status_and_company_verification(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        Company::create([
            'user_id' => $employer->id,
            'name' => 'Unverified Company',
            'is_verified' => false,
        ]);

        $this->actingAs($admin)
            ->getJson('/api/v1/admin/jobs?status=pending')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('status');

        $this->actingAs($admin)
            ->getJson('/api/v1/admin/users?role=admin')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('role');

        $this->actingAs($admin)
            ->getJson('/api/v1/admin/reports?status=pending')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('status');

        $this->actingAs($admin)
            ->getJson('/api/v1/admin/companies?is_verified=false')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.is_verified', false);
    }

    public function test_admin_can_manage_categories_moderate_jobs_suspend_users_and_resolve_reports(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        Storage::fake('public');
        Storage::disk('public')->put('avatars/seeker.png', 'test-image');
        $seeker->seekerProfile()->create(['avatar_path' => 'avatars/seeker.png']);
        $company = Company::create(['user_id' => $employer->id, 'name' => 'Siem Reap Tours']);

        $catRes = $this->actingAs($admin)->postJson('/api/v1/admin/categories', [
            'name' => 'Hospitality',
            'icon' => 'hotel',
        ])->assertCreated();

        $categoryId = $catRes->json('data.id');

        $this->actingAs($admin)
            ->putJson("/api/v1/admin/categories/{$categoryId}", [
                'is_active' => false,
            ])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $job = JobListing::create([
            'company_id' => $company->id,
            'category_id' => $categoryId,
            'title' => 'Tour Guide',
            'slug' => 'tour-guide-sr',
            'description' => 'Lead tours in Angkor.',
            'location' => 'Siem Reap',
            'job_type' => 'full_time',
            'status' => 'published',
        ]);

        $this->actingAs($admin)->getJson('/api/v1/admin/jobs')
            ->assertOk()
            ->assertJsonPath('data.0.title', 'Tour Guide');

        $this->actingAs($admin)->getJson('/api/v1/admin/users?role=job_seeker')
            ->assertOk()
            ->assertJsonPath(
                'data.0.seeker_profile.avatar_url',
                route('profile-images.show', ['filename' => 'seeker.png']),
            )
            ->assertJsonMissingPath('data.0.seeker_profile.avatar_path');

        // Seeker reports job
        $reportRes = $this->actingAs($seeker)->postJson('/api/v1/reports', [
            'reportable_type' => 'job',
            'reportable_id' => $job->id,
            'reason' => 'Misleading salary',
        ])->assertCreated();

        $reportId = $reportRes->json('data.id');

        // Admin rejects job and resolves report
        $this->actingAs($admin)->patchJson("/api/v1/admin/jobs/{$job->id}/moderate", [
            'status' => 'rejected',
            'moderation_note' => 'Please clarify salary range.',
        ])->assertOk()->assertJsonPath('data.status', 'rejected');

        $this->actingAs($admin)->patchJson("/api/v1/admin/reports/{$reportId}", [
            'status' => 'resolved',
            'admin_note' => 'Job rejected for review.',
        ])->assertOk()->assertJsonPath('data.status', 'resolved');

        // Admin suspends seeker
        $this->actingAs($admin)->patchJson("/api/v1/admin/users/{$seeker->id}/status", [
            'status' => 'suspended',
        ])->assertOk()->assertJsonPath('data.status', 'suspended');

        // Admin stats
        $this->actingAs($admin)->getJson('/api/v1/admin/stats')
            ->assertOk()
            ->assertJsonPath('data.rejected_jobs', 1)
            ->assertJsonPath('data.open_reports', 0);

        // Admin verifies company
        $this->actingAs($admin)->patchJson("/api/v1/admin/companies/{$company->id}/verify", [
            'is_verified' => true,
        ])->assertOk()->assertJsonPath('data.is_verified', true);

        // Admin cannot suspend own account
        $this->actingAs($admin)->patchJson("/api/v1/admin/users/{$admin->id}/status", [
            'status' => 'suspended',
        ])->assertUnprocessable();

        // User cannot report own account
        $this->actingAs($employer)->postJson('/api/v1/reports', [
            'reportable_type' => 'user',
            'reportable_id' => $employer->id,
            'reason' => 'Self report test',
        ])->assertUnprocessable();
    }
}
