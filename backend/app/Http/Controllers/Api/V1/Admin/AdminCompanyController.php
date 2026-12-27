<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Company;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminCompanyController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'q' => ['nullable', 'string', 'max:255'],
            'is_verified' => ['sometimes', 'required', 'in:true,false,1,0'],
        ]);
        $query = Company::query()
            ->with('user:id,name,email,status')
            ->withCount('jobs');

        if ($request->has('is_verified')) {
            $query->where('is_verified', $request->boolean('is_verified'));
        }

        if ($search = trim((string) $request->query('q', ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('location', 'like', "%{$search}%");
            });
        }

        return response()->json($query->latest()->paginate(25));
    }

    public function updateVerification(Request $request, Company $company): JsonResponse
    {
        $validated = $request->validate([
            'is_verified' => ['required', 'boolean'],
        ]);

        $company->update(['is_verified' => (bool) $validated['is_verified']]);

        AppNotification::create([
            'user_id' => $company->user_id,
            'type' => 'company_verification_updated',
            'title' => $company->is_verified ? 'Company Verified' : 'Company Verification Removed',
            'body' => $company->is_verified
                ? "Your company \"{$company->name}\" has been verified by an administrator."
                : "Verification badge was removed from \"{$company->name}\".",
            'data' => ['company_id' => $company->id, 'is_verified' => $company->is_verified],
        ]);

        return response()->json(['data' => $company->fresh()]);
    }
}
