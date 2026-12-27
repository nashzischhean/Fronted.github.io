<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Application;
use App\Models\JobListing;
use App\Models\SavedJob;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class JobController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user('sanctum');
        $validated = $request->validate([
            'experience_level' => ['nullable', 'in:entry,junior,mid,senior'],
            'salary_min' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'salary_max' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:50'],
        ]);

        if (isset($validated['salary_min'], $validated['salary_max'])
            && $validated['salary_max'] < $validated['salary_min']) {
            return response()->json([
                'message' => 'Maximum salary must be at least the minimum.',
                'errors' => ['salary_max' => ['Maximum salary must be at least the minimum.']],
            ], 422);
        }

        $query = JobListing::query()
            ->with(['company:id,name,location,logo_path,is_verified', 'category:id,name,slug,icon'])
            ->forStatus('published');

        if ($search = trim((string) $request->query('q', ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('title', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhere('location', 'like', "%{$search}%")
                    ->orWhereHas('company', fn ($cq) => $cq->where('name', 'like', "%{$search}%"));
            });
        }

        if ($categoryId = $request->query('category_id')) {
            $query->where('category_id', (int) $categoryId);
        }

        if ($location = trim((string) $request->query('location', ''))) {
            $query->where('location', 'like', "%{$location}%");
        }

        if ($jobType = $request->query('job_type')) {
            $query->where('job_type', $jobType);
        }

        if ($experienceLevel = $validated['experience_level'] ?? null) {
            $query->where('experience_level', $experienceLevel);
        }

        $salaryMin = $validated['salary_min'] ?? null;
        $salaryMax = $validated['salary_max'] ?? null;
        if ($salaryMin !== null || $salaryMax !== null) {
            $query->where(function ($q) use ($salaryMin, $salaryMax) {
                $q->whereIn('salary_type', ['negotiable', 'competitive'])
                    ->orWhere(function ($numericSalary) use ($salaryMin, $salaryMax) {
                        $numericSalary->where('currency', 'USD');
                        if ($salaryMin !== null) {
                            $numericSalary->whereRaw(
                                'COALESCE(salary_max, salary_min) >= ?',
                                [(int) $salaryMin]
                            );
                        }
                        if ($salaryMax !== null) {
                            $numericSalary->whereRaw(
                                'COALESCE(salary_min, salary_max) <= ?',
                                [(int) $salaryMax]
                            );
                        }
                    });
            });
        }

        if ($companyId = $request->query('company_id')) {
            $query->where('company_id', (int) $companyId);
        }

        $sort = $request->query('sort', 'latest');
        if ($sort === 'salary_desc') {
            $query->orderByDesc('salary_max')->orderByDesc('salary_min');
        } else {
            $query->orderByRaw('COALESCE(posting_date, DATE(created_at)) DESC')->latest();
        }

        $jobs = $query->paginate((int) ($validated['per_page'] ?? 15));

        if ($user) {
            $jobIds = $jobs->getCollection()->pluck('id');
            $savedIds = SavedJob::where('user_id', $user->id)
                ->whereIn('job_id', $jobIds)
                ->pluck('job_id')
                ->flip();
            $appliedIds = Application::where('user_id', $user->id)
                ->whereIn('job_id', $jobIds)
                ->pluck('job_id')
                ->flip();

            $jobs->getCollection()->transform(function (JobListing $job) use ($savedIds, $appliedIds) {
                $job->setAttribute('is_saved', $savedIds->has($job->id));
                $job->setAttribute('has_applied', $appliedIds->has($job->id));

                return $job;
            });
        }

        return response()->json($jobs);
    }

    public function show(Request $request, JobListing $job): JsonResponse
    {
        $user = $request->user('sanctum');
        Gate::forUser($user)->authorize('view', $job);

        $job->load(['company', 'category']);

        if ($user) {
            $job->setAttribute(
                'is_saved',
                SavedJob::where('user_id', $user->id)->where('job_id', $job->id)->exists()
            );
            $job->setAttribute(
                'has_applied',
                Application::where('user_id', $user->id)->where('job_id', $job->id)->exists()
            );
        }

        return response()->json(['data' => $job]);
    }
}
