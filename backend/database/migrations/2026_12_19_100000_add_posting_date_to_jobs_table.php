<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('jobs', function (Blueprint $table) {
            // Existing, immediately published listings have no scheduled start.
            $table->date('posting_date')->nullable();
            $table->index(['status', 'posting_date', 'deadline']);
        });
    }

    public function down(): void
    {
        Schema::table('jobs', function (Blueprint $table) {
            $table->dropIndex(['status', 'posting_date', 'deadline']);
            $table->dropColumn('posting_date');
        });
    }
};
