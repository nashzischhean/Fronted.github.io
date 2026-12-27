<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the administrator account and job categories.
     */
    public function run(): void
    {
        // 1. Administrator account
        User::updateOrCreate(
            ['email' => 'admin@jobconnect.kh'],
            [
                'name' => 'JobConnect Admin',
                'password' => Hash::make('password123'),
                'role' => User::ROLE_ADMIN,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        // 2. Job Categories
        $categoriesData = [
            ['name' => 'Information Technology', 'icon' => 'computer'],
            ['name' => 'Accounting & Finance', 'icon' => 'account_balance'],
            ['name' => 'Sales & Marketing', 'icon' => 'campaign'],
            ['name' => 'Hospitality & Tourism', 'icon' => 'hotel'],
            ['name' => 'Engineering & Construction', 'icon' => 'engineering'],
            ['name' => 'Education & Training', 'icon' => 'school'],
            ['name' => 'NGO & Development', 'icon' => 'volunteer_activism'],
            ['name' => 'Customer Service', 'icon' => 'support_agent'],
        ];

        $categories = [];
        foreach ($categoriesData as $cat) {
            $slug = Str::slug($cat['name']);
            $categories[$slug] = Category::updateOrCreate(
                ['slug' => $slug],
                [
                    'name' => $cat['name'],
                    'icon' => $cat['icon'],
                    'is_active' => true,
                ]
            );
        }

    }
}
