<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('jobs', 'experience_level')) {
            Schema::table('jobs', function (Blueprint $table) {
                $table->string('experience_level')->default('junior');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('jobs', 'experience_level')) {
            Schema::table('jobs', function (Blueprint $table) {
                $table->dropColumn('experience_level');
            });
        }
    }
};
