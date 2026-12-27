<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Database\Schema\Blueprint;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('jobs', function (Blueprint $table) {
            $table->string('salary_type', 20)->nullable()->after('salary_max');
        });

        Schema::table('job_seeker_profiles', function (Blueprint $table) {
            $table->unsignedInteger('expected_salary_min')->nullable()->after('expected_salary');
            $table->unsignedInteger('expected_salary_max')->nullable()->after('expected_salary_min');
        });

        DB::table('jobs')
            ->whereNotNull('salary_min')
            ->whereColumn('salary_min', 'salary_max')
            ->update(['salary_type' => 'fixed']);

        DB::table('jobs')
            ->where(function (Builder $query) {
                $query->whereNotNull('salary_min')->orWhereNotNull('salary_max');
            })
            ->where(function (Builder $query) {
                $query->whereColumn('salary_min', '!=', 'salary_max')
                    ->orWhereNull('salary_min')
                    ->orWhereNull('salary_max');
            })
            ->update(['salary_type' => 'range']);

        DB::table('job_seeker_profiles')
            ->whereNotNull('expected_salary')
            ->update([
                'expected_salary_min' => DB::raw('expected_salary'),
                'expected_salary_max' => DB::raw('expected_salary'),
            ]);
    }

    public function down(): void
    {
        Schema::table('jobs', function (Blueprint $table) {
            $table->dropColumn('salary_type');
        });

        Schema::table('job_seeker_profiles', function (Blueprint $table) {
            $table->dropColumn(['expected_salary_min', 'expected_salary_max']);
        });
    }
};
