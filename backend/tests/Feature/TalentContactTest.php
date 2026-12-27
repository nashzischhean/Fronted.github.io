<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TalentContactTest extends TestCase
{
    use RefreshDatabase;

    public function test_job_seekers_can_browse_and_save_talent(): void
    {
        $candidate = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);
        $viewer = User::factory()->create(['role' => User::ROLE_JOB_SEEKER]);

        $this->getJson('/api/v1/talents?sort=recent')->assertUnauthorized();
        $this->actingAs($viewer)->getJson('/api/v1/talents?sort=recent')
            ->assertOk()->assertJsonFragment(['id' => $candidate->id]);
        $this->getJson("/api/v1/talents/{$candidate->id}")->assertOk();
        $this->postJson('/api/v1/saved-talents', ['candidate_id' => $candidate->id])
            ->assertCreated();
        $this->getJson('/api/v1/saved-talents')->assertOk()
            ->assertJsonFragment(['id' => $candidate->id]);
        $this->deleteJson("/api/v1/saved-talents/{$candidate->id}")->assertOk();
    }

    public function test_only_the_individual_profile_can_share_contacts_and_each_requires_consent(): void
    {
        $owner = User::factory()->create();
        $viewer = User::factory()->create();
        $employer = User::factory()->create(['role' => User::ROLE_EMPLOYER]);
        $detail = "/api/v1/talents/{$owner->id}";
        $settings = '/api/v1/seeker/profile';
        $contacts = ['phone' => '+85512345678', 'telegram' => '@sophea'];

        $this->getJson($detail)->assertUnauthorized();
        $this->actingAs($owner)->putJson($settings, $contacts)->assertOk();
        $this->actingAs($viewer)->getJson($detail)->assertOk()
            ->assertJsonMissingPath('data.contact')
            ->assertJsonMissingPath('data.profile.phone')
            ->assertJsonMissingPath('data.profile.telegram');

        $this->actingAs($owner)->putJson($settings, ['share_phone' => true])->assertOk();
        $this->actingAs($viewer)->getJson($detail)->assertOk()
            ->assertJsonPath('data.contact', ['phone' => $contacts['phone']]);
        $this->actingAs($owner)->putJson($settings, ['share_telegram' => true])->assertOk();
        $this->getJson($settings)->assertOk()
            ->assertJsonPath('profile.share_phone', true)
            ->assertJsonPath('profile.share_telegram', true);
        $this->actingAs($employer)->getJson($detail)->assertOk()->assertJsonPath('data.contact', $contacts);
        $this->getJson('/api/v1/talents?sort=recent')->assertOk()
            ->assertDontSee($contacts['phone'])->assertDontSee($contacts['telegram']);
        $this->postJson('/api/v1/saved-talents', ['candidate_id' => $owner->id])
            ->assertCreated()->assertJsonMissingPath('data.contact');
        $this->getJson('/api/v1/saved-talents')->assertOk()->assertJsonMissingPath('data.0.contact');

        $this->actingAs($owner)->putJson($settings, ['share_phone' => false])->assertOk();
        $this->actingAs($viewer)->getJson($detail)->assertOk()
            ->assertJsonPath('data.contact', ['telegram' => $contacts['telegram']]);
        $this->actingAs($owner)->putJson($settings, ['telegram' => '@replacement'])->assertOk();
        $this->actingAs($viewer)->getJson($detail)->assertOk()->assertJsonMissingPath('data.contact');
    }
}
