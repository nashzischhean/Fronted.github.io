<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Application;
use App\Models\AppNotification;
use App\Models\Company;
use App\Models\JobListing;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class EmployerApplicationController extends Controller
{
    public function allForCompany(Request $request): JsonResponse
    {
        $company = Company::where('user_id', $request->user()->id)->first();
        if (! $company) {
            return response()->json(['data' => []]);
        }

        $query = Application::query()
            ->whereHas('job', fn ($q) => $q->where('company_id', $company->id))
            ->with([
                'job:id,title,location,job_type,salary_min,salary_max,salary_type,currency',
                'user:id,name,email',
                'user.seekerProfile',
                'resume:id,title,original_filename,mime_type,file_size',
            ]);

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        if ($jobId = $request->query('job_id')) {
            $query->where('job_id', (int) $jobId);
        }

        return response()->json($query->latest()->orderByDesc('id')->paginate(20));
    }

    public function index(JobListing $job): JsonResponse
    {
        Gate::authorize('update', $job);

        $applications = Application::query()
            ->where('job_id', $job->id)
            ->with([
                'user:id,name,email',
                'user.seekerProfile',
                'resume:id,title,original_filename,mime_type,file_size',
            ])
            ->latest()
            ->paginate(20);

        return response()->json($applications);
    }

    public function show(Application $application): JsonResponse
    {
        Gate::authorize('view', $application);

        return response()->json([
            'data' => $application->load(['user:id,name,email', 'user.seekerProfile', 'resume', 'job:id,title']),
        ]);
    }

    public function updateStatus(Request $request, Application $application): JsonResponse
    {
        Gate::authorize('updateStatus', $application);

        $validated = $request->validate([
            'status' => ['required', 'in:pending,reviewing,shortlisted,accepted,rejected'],
            'employer_note' => ['nullable', 'string', 'max:2000'],
        ]);

        $application->update($validated);
        $application->load('job:id,title');

        AppNotification::create([
            'user_id' => $application->user_id,
            'type' => 'application_status_updated',
            'title' => 'Application Status Updated',
            'body' => "Your application for {$application->job->title} is now {$application->status}.",
            'data' => [
                'application_id' => $application->id,
                'job_id' => $application->job_id,
                'status' => $application->status,
            ],
        ]);

        return response()->json(['data' => $application->fresh()]);
    }
}
