<?php
namespace Tests\Feature;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
class AdminChatTest extends TestCase {
    use RefreshDatabase;
    public function test_admin_can_message_both_roles_and_receive_replies(): void {
        $admin = User::factory()->create(['role' => 'admin']);
        foreach (['employer', 'job_seeker'] as $role) {
            $user = User::factory()->create(['role' => $role]);
            $this->actingAs($admin)->getJson('/api/v1/admin/users?role='.$role)->assertOk()->assertJsonFragment(['id' => $user->id]);
            $this->actingAs($admin)->postJson('/api/v1/messages', ['receiver_id' => $user->id, 'body' => 'How can we help?'])->assertCreated();
            $this->assertDatabaseHas('notifications', ['user_id' => $user->id, 'type' => 'new_message']);
            $this->actingAs($user)->postJson('/api/v1/messages', ['receiver_id' => $admin->id, 'body' => 'Thank you'])->assertCreated();
            $this->actingAs($admin)->getJson('/api/v1/messages/'.$user->id)->assertOk()->assertJsonCount(2, 'data');
        }
    }
}
