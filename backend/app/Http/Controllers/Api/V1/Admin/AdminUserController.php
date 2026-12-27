<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminUserController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'role' => ['nullable', 'in:job_seeker,employer'],
            'status' => ['nullable', 'in:active,suspended'],
            'q' => ['nullable', 'string', 'max:255'],
        ]);
        $query = User::query()->with([
            'seekerProfile:id,user_id,location,avatar_path',
            'company:id,user_id,name,is_verified',
        ]);

        if ($role = $validated['role'] ?? null) {
            $query->where('role', $role);
        }

        if ($status = $validated['status'] ?? null) {
            $query->where('status', $status);
        }

        if ($search = trim((string) ($validated['q'] ?? ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('email', 'like', "%{$search}%");
            });
        }

        return response()->json($query->latest()->paginate(25));
    }

    public function show(User $user): JsonResponse
    {
        abort_unless(in_array($user->role, [User::ROLE_JOB_SEEKER, User::ROLE_EMPLOYER], true), 404);

        $user->load(['seekerProfile', 'company']);
        return response()->json(['data' => [
            ...$user->only(['id', 'name', 'email', 'role', 'status', 'created_at', 'email_verified_at', 'last_active_at']),
            'avatar_url' => $user->avatar_url,
            'seeker_profile' => $user->seekerProfile,
            'company' => $user->company,
        ]]);
    }

    public function updateStatus(Request $request, User $user): JsonResponse
    {
        if ($user->id === $request->user()->id) {
            return response()->json(['message' => 'Cannot change your own status.'], 422);
        }

        $validated = $request->validate([
            'status' => ['required', 'in:active,suspended'],
        ]);

        $user->update(['status' => $validated['status']]);

        if ($validated['status'] === User::STATUS_SUSPENDED) {
            $user->tokens()->delete();
        }

        return response()->json(['data' => $user->fresh()]);
    }
}
