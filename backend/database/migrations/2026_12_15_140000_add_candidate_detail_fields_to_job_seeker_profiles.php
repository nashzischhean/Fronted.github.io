<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('job_seeker_profiles', function (Blueprint $table): void {
            $table->json('certificates')->nullable();
            $table->json('languages')->nullable();
            $table->string('availability', 40)->nullable();
            $table->string('employment_type', 40)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('job_seeker_profiles', function (Blueprint $table): void {
            $table->dropColumn([
                'certificates',
                'languages',
                'availability',
                'employment_type',
            ]);
        });
    }
};
