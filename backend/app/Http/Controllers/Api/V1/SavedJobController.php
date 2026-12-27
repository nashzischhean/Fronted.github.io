<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JobListing;
use App\Models\SavedJob;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SavedJobController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $saved = SavedJob::query()
            ->where('user_id', $request->user()->id)
            ->with(['job' => fn ($q) => $q->with(['company:id,name,location,logo_path,is_verified', 'category:id,name,slug,icon'])])
            ->latest()
            ->paginate(20);

        return response()->json($saved);
    }

    public function store(Request $request, JobListing $job): JsonResponse
    {
        if ($job->status !== 'published') {
            return response()->json(['message' => 'Only published jobs can be saved.'], 422);
        }

        SavedJob::firstOrCreate([
            'user_id' => $request->user()->id,
            'job_id' => $job->id,
        ]);

        return response()->json(['message' => 'Job saved.'], 201);
    }

    public function destroy(Request $request, JobListing $job): JsonResponse
    {
        SavedJob::where('user_id', $request->user()->id)
            ->where('job_id', $job->id)
            ->delete();

        return response()->json(['message' => 'Job removed from saved list.']);
    }
}
