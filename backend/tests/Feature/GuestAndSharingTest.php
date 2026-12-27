<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class GuestAndSharingTest extends TestCase
{
    use RefreshDatabase;

    public function test_guest_can_browse_and_share_public_jobs_but_cannot_apply(): void
    {
        config(['app.url' => 'https://jobs.example.com']);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $company = Company::create(['user_id' => $employer->id, 'name' => 'Example Co']);
        $category = Category::create(['name' => 'Design', 'slug' => 'design', 'is_active' => true]);
        $job = JobListing::create([
            'company_id' => $company->id, 'category_id' => $category->id,
            'title' => 'Designer', 'slug' => 'designer', 'description' => 'Design work',
            'location' => 'Phnom Penh', 'job_type' => 'full_time', 'status' => 'published',
        ]);
        $url = "https://jobs.example.com/jobs/{$job->id}";
        $this->getJson('/api/v1/jobs')->assertOk()->assertJsonPath('data.0.share_url', $url);
        $this->getJson("/api/v1/jobs/{$job->id}")->assertOk()->assertJsonPath('data.share_url', $url);
        $this->postJson("/api/v1/jobs/{$job->id}/apply")->assertUnauthorized();
        $this->assertDatabaseCount('applications', 0);
        $this->get("/jobs/{$job->id}")->assertOk()->assertSee('Designer')->assertSee($url);
        $job->update(['status' => 'draft']);
        $this->get("/jobs/{$job->id}")->assertNotFound();
        $this->getJson("/api/v1/jobs/{$job->id}")->assertForbidden();
    }
}
