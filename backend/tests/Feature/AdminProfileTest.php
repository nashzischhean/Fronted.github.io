<?php
namespace Tests\Feature;
use App\Models\Company;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
class AdminProfileTest extends TestCase {
    use RefreshDatabase;
    public function test_profile_details_are_restricted_to_admin_and_include_both_roles(): void {
        $admin = User::factory()->create(['role' => 'admin']);
        $seeker = User::factory()->create(['role' => 'job_seeker']);
        $employer = User::factory()->create(['role' => 'employer']);
        $seeker->seekerProfile()->create(['phone' => '012345678', 'location' => 'Kampot', 'avatar_path' => 'avatars/photo.png', 'skills' => ['Dart']]);
        Company::create(['user_id' => $employer->id, 'name' => 'Mekong Studio', 'industry' => 'Technology']);
        $path = '/api/v1/admin/users/'.$seeker->id;
        $this->getJson($path)->assertUnauthorized();
        $this->actingAs($employer)->getJson($path)->assertForbidden();
        $this->actingAs($seeker)->getJson($path)->assertForbidden();
        $this->actingAs($admin)->getJson($path)->assertOk()
            ->assertJsonPath('data.seeker_profile.phone', '012345678')
            ->assertJsonPath('data.seeker_profile.skills.0', 'Dart')
            ->assertJsonPath('data.seeker_profile.avatar_url', route('profile-images.show', ['filename' => 'photo.png']))
            ->assertJsonMissingPath('data.password')->assertJsonMissingPath('data.remember_token')
            ->assertJsonMissingPath('data.seeker_profile.avatar_path');
        $this->actingAs($admin)->getJson('/api/v1/admin/users/'.$employer->id)->assertOk()
            ->assertJsonPath('data.company.name', 'Mekong Studio')
            ->assertJsonPath('data.company.industry', 'Technology');
        $this->actingAs($admin)->getJson('/api/v1/admin/users/'.$admin->id)->assertNotFound();
        $this->actingAs($admin)->getJson('/api/v1/admin/users/99999')->assertNotFound();
    }
}
