<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class EmployerJobController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $company = Company::where('user_id', $request->user()->id)->first();
        if (! $company) {
            return response()->json(['data' => []]);
        }

        $jobs = JobListing::query()
            ->where('company_id', $company->id)
            ->with('category:id,name,slug,icon')
            ->withCount('applications')
            ->latest()
            ->paginate(20);

        return response()->json($jobs);
    }

    public function store(Request $request): JsonResponse
    {
        $company = Company::firstOrCreate(
            ['user_id' => $request->user()->id],
            ['name' => $request->user()->name.' Company']
        );

        $validated = $this->validateJobPayload($request);
        $validated['company_id'] = $company->id;
        $validated['slug'] = Str::slug($validated['title']).'-'.Str::lower(Str::random(6));

        $job = DB::transaction(function () use ($validated, $company) {
            $job = JobListing::create($validated);
            $now = now();
            $notifications = User::query()
                ->where('role', User::ROLE_ADMIN)
                ->where('status', User::STATUS_ACTIVE)
                ->pluck('id')
                ->map(fn ($id) => [
                    'user_id' => $id,
                    'type' => 'new_job_post',
                    'title' => 'New Job Post',
                    'body' => "{$company->name} submitted a job: {$job->title}.",
                    'data' => json_encode(['job_id' => $job->id], JSON_THROW_ON_ERROR),
                    'created_at' => $now,
                    'updated_at' => $now,
                ])->all();
            if ($notifications !== []) {
                AppNotification::insert($notifications);
            }
            return $job;
        });

        return response()->json([
            'data' => $job->load(['category:id,name,slug,icon', 'company:id,name,location,logo_path']),
        ], 201);
    }

    public function show(JobListing $job): JsonResponse
    {
        Gate::authorize('update', $job);

        return response()->json([
            'data' => $job->load(['category:id,name,slug,icon', 'company:id,name,location,logo_path'])
                ->loadCount('applications'),
        ]);
    }

    public function update(Request $request, JobListing $job): JsonResponse
    {
        Gate::authorize('update', $job);

        $validated = $this->validateJobPayload($request, $job);

        $effectiveType = $validated['salary_type'] ?? $job->salary_type;
        if ($effectiveType === 'fixed') {
            $fixedAmount = array_key_exists('salary_min', $validated)
                ? $validated['salary_min']
                : $job->salary_min;
            if ($fixedAmount === null) {
                return response()->json([
                    'message' => 'A fixed salary amount is required.',
                    'errors' => ['salary_min' => ['A fixed salary amount is required.']],
                ], 422);
            }
            $validated['salary_type'] = 'fixed';
            $validated['salary_min'] = $fixedAmount;
            $validated['salary_max'] = $fixedAmount;
        } elseif (in_array($effectiveType, ['negotiable', 'competitive'], true)) {
            $validated['salary_type'] = $effectiveType;
            $validated['salary_min'] = null;
            $validated['salary_max'] = null;
        }

        $effectiveMin = array_key_exists('salary_min', $validated) ? $validated['salary_min'] : $job->salary_min;
        $effectiveMax = array_key_exists('salary_max', $validated) ? $validated['salary_max'] : $job->salary_max;
        if ($effectiveMin !== null && $effectiveMax !== null && $effectiveMax < $effectiveMin) {
            return response()->json([
                'message' => 'The salary max must be greater than or equal to salary min.',
                'errors' => ['salary_max' => ['The salary max must be greater than or equal to salary min.']],
            ], 422);
        }

        if (isset($validated['title']) && $validated['title'] !== $job->title) {
            $validated['slug'] = Str::slug($validated['title']).'-'.Str::lower(Str::random(6));
        }

        if ($job->status === 'rejected' && ($validated['status'] ?? null) === 'published') {
            $validated['status'] = 'draft';
        }

        $job->update($validated);

        return response()->json([
            'data' => $job->fresh()->load(['category:id,name,slug,icon', 'company:id,name,location,logo_path']),
        ]);
    }

    public function updateStatus(Request $request, JobListing $job): JsonResponse
    {
        Gate::authorize('update', $job);

        $validated = $request->validate([
            'status' => ['required', 'in:draft,published,closed'],
        ]);

        if ($job->status === 'rejected' && $validated['status'] === 'published') {
            return response()->json([
                'message' => 'Rejected jobs cannot be published directly without admin review.',
            ], 422);
        }

        $job->update(['status' => $validated['status']]);

        return response()->json(['data' => $job->fresh()]);
    }

    public function destroy(JobListing $job): JsonResponse
    {
        Gate::authorize('delete', $job);

        $job->delete();

        return response()->json(['message' => 'Job deleted.']);
    }

    private function validateJobPayload(Request $request, ?JobListing $job = null): array
    {
        $isUpdate = $job !== null;
        $required = $isUpdate ? 'sometimes' : 'required';
        $categoryRule = $isUpdate
            ? Rule::exists('categories', 'id')
            : Rule::exists('categories', 'id')->where('is_active', true);

        $validated = $request->validate([
            'category_id' => [$required, 'integer', $categoryRule],
            'title' => [$required, 'string', 'max:255'],
            'description' => [$required, 'string', 'max:10000'],
            'requirements' => ['nullable', 'string', 'max:10000'],
            'location' => [$required, 'string', 'max:255', Rule::in(config('cambodia.locations', []))],
            'job_type' => [$required, 'in:full_time,part_time,internship,contract,remote'],
            'experience_level' => ['sometimes', 'in:entry,junior,mid,senior'],
            'salary_type' => ['sometimes', 'nullable', 'in:fixed,range,negotiable,competitive'],
            'salary_min' => ['nullable', 'integer', 'min:0', 'required_if:salary_type,fixed,range'],
            'salary_max' => ['nullable', 'integer', 'min:0', 'required_if:salary_type,range'],
            'currency' => ['sometimes', 'in:USD,KHR'],
            'status' => ['sometimes', 'in:draft,published,closed'],
            'posting_date' => ['sometimes', 'required', 'date_format:Y-m-d'],
            'deadline' => ['sometimes', 'required', 'date_format:Y-m-d'],
        ]);

        $postingDate = $validated['posting_date'] ?? $job?->posting_date?->toDateString();
        $deadline = $validated['deadline'] ?? $job?->deadline?->toDateString();
        if ($postingDate && (! $deadline || $deadline < $postingDate)) {
            throw ValidationException::withMessages([
                'deadline' => ['Choose an expiration date on or after the posting date.'],
            ]);
        }

        if (($validated['salary_type'] ?? null) === 'fixed') {
            $validated['salary_max'] = $validated['salary_min'];
        } elseif (in_array($validated['salary_type'] ?? null, ['negotiable', 'competitive'], true)) {
            $validated['salary_min'] = null;
            $validated['salary_max'] = null;
        }

        if (isset($validated['salary_min'], $validated['salary_max'])
            && $validated['salary_max'] < $validated['salary_min']) {
            throw ValidationException::withMessages([
                'salary_max' => ['The maximum salary must be at least the minimum salary.'],
            ]);
        }

        return $validated;
    }
}
