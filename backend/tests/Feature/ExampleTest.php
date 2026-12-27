<?php

namespace Tests\Feature;

// use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * A basic test example.
     */
    public function test_the_application_returns_a_successful_response(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
    }

    public function test_cambodia_locations_are_available_from_the_api(): void
    {
        $response = $this->getJson('/api/v1/locations');

        $response
            ->assertOk()
            ->assertJsonCount(26, 'data')
            ->assertJsonPath('data.0', 'Phnom Penh')
            ->assertJsonPath('data.15', 'Preah Sihanouk')
            ->assertJsonPath('data.25', 'Remote');
    }
}
