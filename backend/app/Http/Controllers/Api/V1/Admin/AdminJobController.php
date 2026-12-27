<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\JobListing;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminJobController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['nullable', 'in:draft,published,scheduled,expired,closed,rejected'],
            'q' => ['nullable', 'string', 'max:255'],
        ]);
        $query = JobListing::query()
            ->with(['company:id,user_id,name,location', 'category:id,name'])
            ->withCount('applications');

        if ($status = $validated['status'] ?? null) {
            $query->forStatus($status);
        }

        if ($search = trim((string) ($validated['q'] ?? ''))) {
            $query->where('title', 'like', "%{$search}%");
        }

        return response()->json($query->latest()->paginate(25));
    }

    public function moderate(Request $request, JobListing $job): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'in:published,rejected,closed'],
            'moderation_note' => ['nullable', 'string', 'max:500'],
        ]);

        $job->update($validated);
        $job->load('company');

        AppNotification::create([
            'user_id' => $job->company->user_id,
            'type' => 'job_moderated',
            'title' => 'Job Post Moderated',
            'body' => "Your job \"{$job->title}\" status is now {$job->status}."
                .(! empty($validated['moderation_note']) ? " Note: {$validated['moderation_note']}" : ''),
            'data' => ['job_id' => $job->id, 'status' => $job->status],
        ]);

        return response()->json(['data' => $job->fresh()]);
    }

    public function destroy(JobListing $job): JsonResponse
    {
        $job->delete();

        return response()->json(['message' => 'Job deleted.']);
    }
}
