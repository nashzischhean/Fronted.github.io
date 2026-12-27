<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('applications', function (Blueprint $table) {
            $table->enum('status', [
                'pending',
                'reviewing',
                'shortlisted',
                'interview',
                'accepted',
                'rejected',
                'withdrawn',
            ])->default('pending')->change();
        });
    }

    public function down(): void
    {
        Schema::table('applications', function (Blueprint $table) {
            $table->enum('status', [
                'pending',
                'reviewing',
                'shortlisted',
                'accepted',
                'rejected',
            ])->default('pending')->change();
        });
    }
};
