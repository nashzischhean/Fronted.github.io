<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Company;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminJobNotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_new_job_notifies_each_active_admin_and_can_be_marked_read(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN, 'status' => User::STATUS_ACTIVE]);
        $otherAdmin = User::factory()->create(['role' => User::ROLE_ADMIN, 'status' => User::STATUS_ACTIVE]);
        $suspendedAdmin = User::factory()->create(['role' => User::ROLE_ADMIN, 'status' => User::STATUS_SUSPENDED]);
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        Company::create(['user_id' => $employer->id, 'name' => 'Test Company']);
        $category = Category::create(['name' => 'Technology', 'slug' => 'technology', 'is_active' => true]);

        $response = $this->actingAs($employer)->postJson('/api/v1/employer/jobs', [
            'category_id' => $category->id,
            'title' => 'Flutter Developer',
            'description' => 'Build mobile apps',
            'location' => 'Phnom Penh',
            'job_type' => 'full_time',
            'status' => 'draft',
        ])->assertCreated();
        $jobId = $response->json('data.id');

        $this->assertDatabaseHas('notifications', ['user_id' => $admin->id, 'type' => 'new_job_post', 'read_at' => null]);
        $this->assertDatabaseHas('notifications', ['user_id' => $otherAdmin->id, 'type' => 'new_job_post', 'read_at' => null]);
        $this->assertDatabaseMissing('notifications', ['user_id' => $suspendedAdmin->id, 'type' => 'new_job_post']);
        $this->assertDatabaseMissing('notifications', ['user_id' => $employer->id, 'type' => 'new_job_post']);
        $notification = $this->actingAs($admin)->getJson('/api/v1/notifications')
            ->assertOk()->assertJsonPath('unread_count', 1)
            ->assertJsonPath('notifications.data.0.data.job_id', $jobId)
            ->json('notifications.data.0.id');
        $this->getJson("/api/v1/jobs/{$jobId}")->assertOk();
        $this->patchJson("/api/v1/notifications/{$notification}/read")->assertOk();
        $this->getJson('/api/v1/notifications')->assertOk()->assertJsonPath('unread_count', 0)
            ->assertJsonCount(1, 'notifications.data');
        $this->actingAs($otherAdmin)->getJson('/api/v1/notifications')->assertJsonPath('unread_count', 1);
    }
}
