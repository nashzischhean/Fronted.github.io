<?php
namespace Tests\Feature;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
class FeedbackTest extends TestCase {
    use RefreshDatabase;
    public function test_members_submit_feedback_and_only_admin_can_manage_it(): void {
        $seeker = User::factory()->create(['role' => 'job_seeker']);
        $employer = User::factory()->create(['role' => 'employer']);
        $admin = User::factory()->create(['role' => 'admin']);
        $this->postJson('/api/v1/feedback', [])->assertUnauthorized();
        $this->actingAs($seeker)->postJson('/api/v1/feedback', ['category' => 'problem', 'message' => 'A problem'])->assertCreated();
        $this->actingAs($employer)->postJson('/api/v1/feedback', ['category' => 'feature', 'message' => 'An idea'])->assertCreated();
        $this->actingAs($seeker)->postJson('/api/v1/feedback', ['category' => 'invalid', 'message' => 'x'])->assertUnprocessable();
        $this->actingAs($seeker)->getJson('/api/v1/admin/feedback')->assertForbidden();
        $this->actingAs($seeker)->patchJson('/api/v1/admin/feedback/1', ['status' => 'resolved'])->assertForbidden();
        $this->actingAs($admin)->getJson('/api/v1/admin/feedback')->assertOk()->assertJsonCount(2, 'data');
        $this->actingAs($admin)->patchJson('/api/v1/admin/feedback/1', ['status' => 'resolved', 'admin_note' => 'Done'])->assertOk()->assertJsonPath('data.status', 'resolved');
        $this->assertDatabaseHas('feedback', ['id' => 1, 'admin_note' => 'Done', 'status' => 'resolved']);
    }
}
