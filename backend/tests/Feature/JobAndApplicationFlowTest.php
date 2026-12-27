<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class JobAndApplicationFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_employer_publishes_job_and_seeker_uploads_resume_applies_and_tracks_status(): void
    {
        Storage::fake('resumes');

        $category = Category::create([
            'name' => 'Information Technology',
            'slug' => 'information-technology',
            'is_active' => true,
        ]);

        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        Company::create(['user_id' => $employer->id, 'name' => 'Mekong Digital']);

        $otherEmployer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        Company::create(['user_id' => $otherEmployer->id, 'name' => 'Other Co']);

        // Employer creates job
        $jobRes = $this->actingAs($employer)->postJson('/api/v1/employer/jobs', [
            'category_id' => $category->id,
            'title' => 'Backend Laravel Engineer',
            'description' => 'Build REST APIs',
            'location' => 'Phnom Penh',
            'job_type' => 'full_time',
            'experience_level' => 'senior',
            'salary_min' => 800,
            'salary_max' => 1500,
            'currency' => 'USD',
            'status' => 'published',
        ])->assertCreated();

        $jobId = $jobRes->json('data.id');

        // Public search & filter
        $this->getJson('/api/v1/jobs?q=Laravel&location=Phnom+Penh&salary_min=1000&experience_level=senior')
            ->assertOk()
            ->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/jobs?experience_level=entry')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        // Seeker uploads PDF CV
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $pdf = UploadedFile::fake()->create('my_cv.pdf', 120, 'application/pdf');

        $resumeRes = $this->actingAs($seeker)->post('/api/v1/resumes', [
            'title' => 'My Main CV',
            'file' => $pdf,
        ], ['Accept' => 'application/json'])->assertCreated();

        $resumeId = $resumeRes->json('data.id');

        // Unrelated employer cannot download seeker CV
        $this->actingAs($otherEmployer)
            ->get("/api/v1/resumes/{$resumeId}/download")
            ->assertForbidden();

        // Seeker saves and applies for job
        $this->actingAs($seeker)->postJson("/api/v1/jobs/{$jobId}/save")->assertCreated();

        $applyRes = $this->actingAs($seeker)->postJson("/api/v1/jobs/{$jobId}/apply", [
            'resume_id' => $resumeId,
            'cover_letter' => 'Excited to join Mekong Digital.',
        ])->assertCreated();

        $applicationId = $applyRes->json('data.id');

        $this->actingAs($employer)->getJson("/api/v1/employer/applications?job_id={$jobId}")
            ->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.job.title', 'Backend Laravel Engineer')
            ->assertJsonPath('data.0.user.email', $seeker->email)
            ->assertJsonPath('data.0.cover_letter', 'Excited to join Mekong Digital.')
            ->assertJsonPath('data.0.resume.original_filename', 'my_cv.pdf')
            ->assertJsonMissingPath('data.0.resume.file_path');
        $this->actingAs($otherEmployer)->getJson("/api/v1/employer/applications?job_id={$jobId}")
            ->assertOk()->assertJsonCount(0, 'data');
        $this->actingAs($otherEmployer)->getJson("/api/v1/employer/applications/{$applicationId}")
            ->assertForbidden();
        $this->actingAs($seeker)->getJson('/api/v1/employer/applications')->assertForbidden();

        // Duplicate application rejected
        $this->actingAs($seeker)->postJson("/api/v1/jobs/{$jobId}/apply", [
            'resume_id' => $resumeId,
        ])->assertUnprocessable();

        // Target employer CAN download applicant CV and update status
        $this->actingAs($employer)
            ->get("/api/v1/resumes/{$resumeId}/download")
            ->assertOk();

        $this->actingAs($employer)->patchJson("/api/v1/employer/applications/{$applicationId}/status", [
            'status' => 'shortlisted',
            'employer_note' => 'Strong Laravel portfolio.',
        ])->assertOk()->assertJsonPath('data.status', 'shortlisted');

        // Seeker receives notification
        $this->actingAs($seeker)
            ->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonPath('unread_count', 1);

        $endpoint = '/api/v1/messages/conversations';
        $this->actingAs($otherEmployer)->postJson($endpoint, ['application_id' => $applicationId])->assertForbidden();
        $this->actingAs($seeker)->postJson($endpoint, ['application_id' => $applicationId])->assertForbidden();
        $this->actingAs($employer)->postJson($endpoint, ['application_id' => $applicationId])
            ->assertOk()->assertJsonPath('data.user.id', $seeker->id)
            ->assertJsonMissingPath('data.user.email');
        $this->postJson($endpoint, ['application_id' => $applicationId])->assertOk();
        $this->assertDatabaseCount('conversations', 1);
        $this->getJson($endpoint)->assertOk()->assertJsonPath('data.0.user.id', $seeker->id)
            ->assertJsonMissingPath('data.0.user.email');
        $this->postJson('/api/v1/messages', ['receiver_id' => $seeker->id, 'body' => 'Hello'])
            ->assertCreated();
        $this->actingAs($seeker)->getJson($endpoint)->assertOk()
            ->assertJsonPath('data.0.unread_count', 1);
        $this->getJson('/api/v1/notifications')->assertOk()->assertJsonFragment(['type' => 'new_message']);
        $this->getJson("/api/v1/messages/{$employer->id}")->assertOk()->assertJsonPath('data.0.body', 'Hello');
        $this->postJson('/api/v1/messages', ['receiver_id' => $employer->id, 'body' => 'Hello back'])
            ->assertCreated();
        $this->actingAs($employer)->getJson("/api/v1/messages/{$seeker->id}")
            ->assertOk()->assertJsonPath('data.1.body', 'Hello back');
    }

    public function test_job_page_size_is_validated(): void
    {
        foreach (['0', '-1', 'abc', '51'] as $size) {
            $this->getJson('/api/v1/jobs?per_page='.$size)
                ->assertUnprocessable()
                ->assertJsonValidationErrors('per_page');
        }

        $this->getJson('/api/v1/jobs?per_page=1')
            ->assertOk()
            ->assertJsonPath('per_page', 1);
    }

    public function test_deadline_today_allows_applying_and_past_deadline_rejects(): void
    {
        $this->travelTo(Carbon::parse('2026-12-29 08:00:00 UTC'));
        Storage::fake('resumes');

        $category = Category::create(['name' => 'Design', 'slug' => 'design', 'is_active' => true]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $company = Company::create(['user_id' => $employer->id, 'name' => 'Khmer Creative']);
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        $pdf = UploadedFile::fake()->create('cv.pdf', 80, 'application/pdf');
        $resumeRes = $this->actingAs($seeker)->post('/api/v1/resumes', [
            'title' => 'Primary CV',
            'file' => $pdf,
        ], ['Accept' => 'application/json'])->assertCreated();

        $resumeId = $resumeRes->json('data.id');

        $todayJobRes = $this->actingAs($employer)->postJson('/api/v1/employer/jobs', [
            'category_id' => $category->id,
            'title' => 'UI Designer',
            'description' => 'Design mobile apps',
            'location' => 'Phnom Penh',
            'job_type' => 'full_time',
            'salary_max' => 900,
            'deadline' => now()->toDateString(),
        ])->assertCreated();

        $this->actingAs($seeker)->postJson("/api/v1/jobs/{$todayJobRes->json('data.id')}/apply", [
            'resume_id' => $resumeId,
        ])->assertCreated();

        $expiredJobRes = $this->actingAs($employer)->postJson('/api/v1/employer/jobs', [
            'category_id' => $category->id,
            'title' => 'Expired Role',
            'description' => 'Old posting',
            'location' => 'Phnom Penh',
            'job_type' => 'contract',
            'deadline' => now()->subDay()->toDateString(),
        ])->assertCreated();

        $this->actingAs($seeker)->postJson("/api/v1/jobs/{$expiredJobRes->json('data.id')}/apply", [
            'resume_id' => $resumeId,
        ])->assertUnprocessable();
    }

    public function test_job_window_uses_inclusive_cambodia_dates_across_discovery_and_applications(): void
    {
        $this->travelTo(Carbon::parse('2026-12-16 16:59:59 UTC'));
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $other = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $category = Category::create(['name' => 'Design', 'slug' => 'design', 'is_active' => true]);
        $payload = [
            'title' => 'Designer',
            'description' => 'Design mobile apps',
            'category_id' => $category->id,
            'location' => 'Phnom Penh',
            'job_type' => 'full_time',
            'posting_date' => '2026-12-17',
            'deadline' => '2026-12-29',
        ];
        $this->actingAs($employer)->postJson('/api/v1/employer/jobs', ['deadline' => '2026-12-16'] + $payload)
            ->assertJsonValidationErrors('deadline');
        $created = $this->postJson('/api/v1/employer/jobs', $payload)->assertCreated()
            ->assertJsonPath('data.status', 'scheduled')->assertJsonPath('data.posting_date', '2026-12-17');
        $id = $created->json('data.id');
        $companyId = $created->json('data.company_id');
        $this->putJson("/api/v1/employer/jobs/{$id}", ['posting_date' => '2026-12-30'])
            ->assertJsonValidationErrors('deadline');
        $this->actingAs($seeker)->getJson('/api/v1/jobs')->assertJsonCount(0, 'data');
        $this->getJson("/api/v1/jobs/{$id}")->assertForbidden();
        $this->postJson("/api/v1/jobs/{$id}/apply")->assertUnprocessable()
            ->assertJsonPath('message', 'This job is not accepting applications.');

        $this->travelTo(Carbon::parse('2026-12-16 17:00:00 UTC'));
        $this->getJson('/api/v1/jobs')->assertJsonPath('data.0.status', 'published');
        $this->getJson('/api/v1/categories')->assertJsonPath('data.0.jobs_count', 1);
        $this->getJson("/api/v1/companies/{$companyId}")->assertJsonCount(1, 'data.jobs');
        $this->postJson("/api/v1/jobs/{$id}/save")->assertCreated();
        $resume = $seeker->resumes()->create([
            'title' => 'CV', 'original_filename' => 'cv.pdf', 'file_path' => 'private/cv.pdf',
            'mime_type' => 'application/pdf', 'file_size' => 100,
        ]);
        $this->travelTo(Carbon::parse('2026-12-29 16:59:59 UTC'));
        $this->postJson("/api/v1/jobs/{$id}/apply", ['resume_id' => $resume->id])->assertCreated();

        $this->travelTo(Carbon::parse('2026-12-29 17:00:00 UTC'));
        $this->getJson('/api/v1/saved-jobs')->assertJsonPath('data.0.job.status', 'expired');
        $this->getJson("/api/v1/jobs/{$id}")->assertJsonPath('data.status', 'expired');
        $this->getJson('/api/v1/jobs')->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/categories')->assertJsonPath('data.0.jobs_count', 0);
        $this->getJson("/api/v1/companies/{$companyId}")->assertJsonCount(0, 'data.jobs');
        $this->actingAs($other)->postJson("/api/v1/jobs/{$id}/apply")->assertUnprocessable()
            ->assertJsonPath('message', 'The application deadline has passed.');
        $this->assertDatabaseCount('applications', 1);
        $this->actingAs($employer)->getJson('/api/v1/employer/jobs')
            ->assertJsonPath('data.0.status', 'expired')->assertJsonPath('data.0.applications_count', 1);
        $this->getJson('/api/v1/employer/applications')->assertJsonCount(1, 'data');
        $this->putJson("/api/v1/employer/jobs/{$id}", ['deadline' => '2026-12-31'])
            ->assertJsonPath('data.status', 'published');
        $this->assertSame(1, JobListing::forStatus('published')->count());
    }

    public function test_resume_default_flag_and_messaging_application_authorization(): void
    {
        Storage::fake('resumes');

        $category = Category::create(['name' => 'Finance', 'slug' => 'finance', 'is_active' => true]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $company = Company::create(['user_id' => $employer->id, 'name' => 'Bayon Bank']);
        $seeker = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $outsider = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        // First resume defaults to true
        $first = $this->actingAs($seeker)->post('/api/v1/resumes', [
            'title' => 'CV 1',
            'file' => UploadedFile::fake()->create('cv1.pdf', 50, 'application/pdf'),
        ], ['Accept' => 'application/json'])->assertCreated();
        $this->assertTrue($first->json('data.is_default'));

        // Second resume with string '0' must NOT override default
        $second = $this->actingAs($seeker)->post('/api/v1/resumes', [
            'title' => 'CV 2',
            'file' => UploadedFile::fake()->create('cv2.pdf', 50, 'application/pdf'),
            'is_default' => '0',
        ], ['Accept' => 'application/json'])->assertCreated();
        $this->assertFalse($second->json('data.is_default'));

        // Job + application
        $job = $this->actingAs($employer)->postJson('/api/v1/employer/jobs', [
            'category_id' => $category->id,
            'title' => 'Accountant',
            'description' => 'Manage accounts',
            'location' => 'Phnom Penh',
            'job_type' => 'full_time',
        ])->assertCreated();

        $app = $this->actingAs($seeker)->postJson("/api/v1/jobs/{$job->json('data.id')}/apply", [
            'resume_id' => $first->json('data.id'),
        ])->assertCreated();

        $appId = $app->json('data.id');

        $this->actingAs($seeker)
            ->patchJson("/api/v1/applications/{$appId}/withdraw")
            ->assertOk()
            ->assertJsonPath('data.status', 'withdrawn');

        $this->actingAs($seeker)
            ->getJson('/api/v1/applications?status=pending')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->actingAs($outsider)
            ->patchJson("/api/v1/applications/{$appId}/withdraw")
            ->assertForbidden();

        // Employer lists company-wide applications
        $this->actingAs($employer)->getJson('/api/v1/employer/applications')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        // Employer sends message linked to the application
        $this->actingAs($employer)->postJson('/api/v1/messages', [
            'receiver_id' => $seeker->id,
            'application_id' => $appId,
            'body' => 'Can you come for an interview on Friday?',
        ])->assertCreated();

        // Outsider cannot link someone else's application_id
        $this->actingAs($outsider)->postJson('/api/v1/messages', [
            'receiver_id' => $employer->id,
            'application_id' => $appId,
            'body' => 'Fake thread link',
        ])->assertForbidden();

        // Seeker checks conversations and thread
        Storage::fake('public');
        Storage::disk('public')->put('avatars/seeker.png', 'test-image');
        $seeker->seekerProfile()->create(['avatar_path' => 'avatars/seeker.png']);
        $avatarUrl = route('profile-images.show', ['filename' => 'seeker.png']);

        $this->actingAs($employer)->getJson('/api/v1/messages/conversations')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.user.seeker_profile.avatar_url', $avatarUrl)
            ->assertJsonMissingPath('data.0.user.seeker_profile.avatar_path');

        $this->actingAs($seeker)->getJson("/api/v1/messages/{$employer->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }
}
