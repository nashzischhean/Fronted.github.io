<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('jobs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('company_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->string('title');
            $table->string('slug')->unique();
            $table->text('description');
            $table->text('requirements')->nullable();
            $table->string('location');
            $table->enum('job_type', ['full_time', 'part_time', 'internship', 'contract', 'remote'])->default('full_time');
            $table->string('experience_level')->default('junior');
            $table->unsignedInteger('salary_min')->nullable();
            $table->unsignedInteger('salary_max')->nullable();
            $table->enum('currency', ['USD', 'KHR'])->default('USD');
            $table->enum('status', ['draft', 'published', 'closed', 'rejected'])->default('published');
            $table->string('moderation_note')->nullable();
            $table->date('deadline')->nullable();
            $table->timestamps();

            $table->index(['status', 'category_id']);
            $table->index('location');
            $table->index('job_type');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('jobs');
    }
};
