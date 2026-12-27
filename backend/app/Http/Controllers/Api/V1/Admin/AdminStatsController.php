<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Application;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\Report;
use App\Models\User;
use Illuminate\Http\JsonResponse;

class AdminStatsController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => [
                'total_users' => User::count(),
                'job_seekers' => User::where('role', User::ROLE_JOB_SEEKER)->count(),
                'employers' => User::where('role', User::ROLE_EMPLOYER)->count(),
                'suspended_users' => User::where('status', User::STATUS_SUSPENDED)->count(),
                'companies' => Company::count(),
                'verified_companies' => Company::where('is_verified', true)->count(),
                'total_jobs' => JobListing::count(),
                'draft_jobs' => JobListing::where('status', 'draft')->count(),
                'published_jobs' => JobListing::forStatus('published')->count(),
                'scheduled_jobs' => JobListing::forStatus('scheduled')->count(),
                'expired_jobs' => JobListing::forStatus('expired')->count(),
                'closed_jobs' => JobListing::where('status', 'closed')->count(),
                'rejected_jobs' => JobListing::where('status', 'rejected')->count(),
                'applications' => Application::count(),
                'pending_applications' => Application::where('status', 'pending')->count(),
                'open_reports' => Report::where('status', 'open')->count(),
            ],
        ]);
    }
}
