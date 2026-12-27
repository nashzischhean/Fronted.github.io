<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Application;
use App\Models\AppNotification;
use App\Models\JobListing;
use App\Models\Resume;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class SeekerApplicationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['nullable', 'in:pending,reviewing,shortlisted,interview,accepted,rejected,withdrawn'],
        ]);

        $query = Application::query()
            ->where('user_id', $request->user()->id)
            ->with([
                'job:id,company_id,category_id,title,location,job_type,salary_min,salary_max,salary_type,currency,status,posting_date,deadline',
                'job.company:id,name,logo_path',
                'resume:id,title,original_filename',
            ]);

        if (! empty($validated['status'])) {
            $query->where('status', $validated['status']);
        }

        $applications = $query
            ->latest()
            ->paginate(20);

        return response()->json($applications);
    }

    public function withdraw(Request $request, Application $application): JsonResponse
    {
        if ($application->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Forbidden.'], 403);
        }

        if (! in_array($application->status, ['pending', 'reviewing', 'shortlisted'], true)) {
            return response()->json([
                'message' => 'This application can no longer be withdrawn.',
            ], 422);
        }

        $application->update(['status' => 'withdrawn']);

        return response()->json([
            'data' => $application->fresh()->load(['job.company', 'resume']),
        ]);
    }

    public function store(Request $request, JobListing $job): JsonResponse
    {
        if ($job->status === 'expired') {
            return response()->json(['message' => 'The application deadline has passed.'], 422);
        }

        if ($job->status !== 'published') {
            return response()->json(['message' => 'This job is not accepting applications.'], 422);
        }

        $user = $request->user();

        if (Application::where('job_id', $job->id)->where('user_id', $user->id)->exists()) {
            return response()->json(['message' => 'You have already applied for this job.'], 422);
        }

        $validated = $request->validate([
            'resume_id' => ['required', 'integer', 'exists:resumes,id'],
            'cover_letter' => ['nullable', 'string', 'max:3000'],
        ]);

        $resume = Resume::findOrFail($validated['resume_id']);
        if ($resume->user_id !== $user->id) {
            return response()->json(['message' => 'Selected resume does not belong to you.'], 403);
        }

        $application = Application::create([
            'job_id' => $job->id,
            'user_id' => $user->id,
            'resume_id' => $resume->id,
            'cover_letter' => $validated['cover_letter'] ?? null,
            'status' => 'pending',
        ]);

        $job->load('company');
        AppNotification::create([
            'user_id' => $job->company->user_id,
            'type' => 'new_application',
            'title' => 'New Job Application',
            'body' => "{$user->name} applied for {$job->title}.",
            'data' => [
                'application_id' => $application->id,
                'job_id' => $job->id,
            ],
        ]);

        return response()->json([
            'data' => $application->load(['job.company', 'resume']),
        ], 201);
    }

    public function show(Application $application): JsonResponse
    {
        Gate::authorize('view', $application);

        return response()->json([
            'data' => $application->load(['job.company', 'resume']),
        ]);
    }
}
