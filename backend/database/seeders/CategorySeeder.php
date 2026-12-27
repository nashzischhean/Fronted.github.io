<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            ['name' => 'Information Technology', 'icon' => 'computer'],
            ['name' => 'Banking & Finance', 'icon' => 'account_balance'],
            ['name' => 'Sales & Marketing', 'icon' => 'campaign'],
            ['name' => 'Hospitality & Tourism', 'icon' => 'hotel'],
            ['name' => 'Engineering & Construction', 'icon' => 'engineering'],
            ['name' => 'Education & Training', 'icon' => 'school'],
            ['name' => 'Healthcare', 'icon' => 'local_hospital'],
            ['name' => 'Administration & HR', 'icon' => 'badge'],
        ];

        foreach ($categories as $item) {
            Category::updateOrCreate(
                ['slug' => Str::slug($item['name'])],
                [
                    'name' => $item['name'],
                    'icon' => $item['icon'],
                    'is_active' => true,
                ]
            );
        }
    }
}
