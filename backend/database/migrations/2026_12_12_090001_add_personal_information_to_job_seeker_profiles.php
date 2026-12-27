<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('job_seeker_profiles', function (Blueprint $table) {
            $table->string('gender', 30)->nullable();
            $table->unsignedSmallInteger('birth_year')->nullable();
            $table->string('telegram')->nullable();
            $table->json('preferred_categories')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('job_seeker_profiles', function (Blueprint $table) {
            $table->dropColumn([
                'gender',
                'birth_year',
                'telegram',
                'preferred_categories',
            ]);
        });
    }
};
