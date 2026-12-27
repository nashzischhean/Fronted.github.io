<?php

namespace Tests\Feature;

use Database\Seeders\DatabaseSeeder;
use Database\Seeders\DemoSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SeederAccountsTest extends TestCase
{
    use RefreshDatabase;

    public function test_seeders_do_not_create_demo_employers_or_companies(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->seed(DemoSeeder::class);

        $this->assertDatabaseCount('companies', 0);
        $this->assertDatabaseCount('jobs', 0);
        $this->assertDatabaseMissing('users', ['role' => 'employer']);
        $this->assertDatabaseHas('users', ['role' => 'admin']);
    }
}
