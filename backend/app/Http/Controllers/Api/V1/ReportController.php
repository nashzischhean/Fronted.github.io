<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Company;
use App\Models\JobListing;
use App\Models\Report;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    private const REPORTABLE_MAP = [
        'job' => JobListing::class,
        'user' => User::class,
        'company' => Company::class,
    ];

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'reportable_type' => ['required', 'in:job,user,company'],
            'reportable_id' => ['required', 'integer'],
            'reason' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string', 'max:2000'],
        ]);

        if ($validated['reportable_type'] === 'user' && (int) $validated['reportable_id'] === $request->user()->id) {
            return response()->json(['message' => 'You cannot report your own account.'], 422);
        }

        $modelClass = self::REPORTABLE_MAP[$validated['reportable_type']];
        if (! $modelClass::whereKey($validated['reportable_id'])->exists()) {
            return response()->json(['message' => 'Reported item not found.'], 404);
        }

        $alreadyOpen = Report::query()
            ->where('reporter_id', $request->user()->id)
            ->where('reportable_type', $validated['reportable_type'])
            ->where('reportable_id', $validated['reportable_id'])
            ->where('status', 'open')
            ->exists();

        if ($alreadyOpen) {
            return response()->json([
                'message' => 'You already have an open report for this item.',
            ], 422);
        }

        $report = Report::create([
            'reporter_id' => $request->user()->id,
            'reportable_type' => $validated['reportable_type'],
            'reportable_id' => $validated['reportable_id'],
            'reason' => $validated['reason'],
            'description' => $validated['description'] ?? null,
            'status' => 'open',
        ]);

        return response()->json(['data' => $report], 201);
    }
}
