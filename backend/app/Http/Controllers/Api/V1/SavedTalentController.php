<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SavedTalent;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SavedTalentController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $saved = SavedTalent::query()
            ->where('employer_id', $request->user()->id)
            ->whereHas('candidate', function ($query): void {
                $query->where('role', User::ROLE_JOB_SEEKER)
                    ->where('status', User::STATUS_ACTIVE);
            })
            ->with(['candidate' => function ($query): void {
                $query->with('seekerProfile:id,user_id,location,gender,birth_year,headline,bio,skills,experience_years,work_experience,certificates,languages,availability,employment_type,education,expected_salary,expected_salary_min,expected_salary_max,avatar_path,updated_at');
            }])
            ->latest()
            ->paginate(24)
            ->withQueryString();

        $saved->getCollection()->transform(
            fn (SavedTalent $item): array => TalentController::present($item->candidate, true)
        );

        return response()->json($saved);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'candidate_id' => ['required', 'integer', 'exists:users,id'],
        ]);

        $candidate = User::query()
            ->where('role', User::ROLE_JOB_SEEKER)
            ->where('status', User::STATUS_ACTIVE)
            ->findOrFail($validated['candidate_id']);

        SavedTalent::query()->firstOrCreate([
            'employer_id' => $request->user()->id,
            'candidate_id' => $candidate->id,
        ]);

        $candidate->load('seekerProfile:id,user_id,location,gender,birth_year,headline,bio,skills,experience_years,work_experience,certificates,languages,availability,employment_type,education,expected_salary,expected_salary_min,expected_salary_max,avatar_path,updated_at');

        return response()->json([
            'data' => TalentController::present($candidate, true),
            'message' => 'Candidate saved.',
        ], 201);
    }

    public function destroy(Request $request, int $candidate): JsonResponse
    {
        SavedTalent::query()
            ->where('employer_id', $request->user()->id)
            ->where('candidate_id', $candidate)
            ->delete();

        return response()->json(['data' => ['candidate_id' => $candidate, 'is_saved' => false]]);
    }
}
