<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Report;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminReportController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['nullable', 'in:open,reviewed,resolved,dismissed'],
            'q' => ['nullable', 'string', 'max:255'],
        ]);
        $query = Report::query()->with('reporter:id,name,email,role,avatar_path');

        if ($status = $validated['status'] ?? null) {
            $query->where('status', $status);
        }

        if ($search = trim((string) ($validated['q'] ?? ''))) {
            $query->where(function ($query) use ($search) {
                $query->where('reason', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhereHas('reporter', function ($reporter) use ($search) {
                        $reporter->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        return response()->json($query->latest()->paginate(25));
    }

    public function update(Request $request, Report $report): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'in:open,reviewed,resolved,dismissed'],
            'admin_note' => ['nullable', 'string', 'max:500'],
        ]);

        $report->update($validated);

        return response()->json(['data' => $report->fresh()]);
    }
}
