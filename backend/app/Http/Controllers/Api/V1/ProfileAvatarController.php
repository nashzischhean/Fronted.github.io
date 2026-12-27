<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JobSeekerProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class ProfileAvatarController extends Controller
{
    public function show(string $filename)
    {
        abort_unless(
            preg_match('/\A[a-zA-Z0-9][a-zA-Z0-9._-]*\z/', $filename) === 1,
            404,
        );

        $path = "avatars/{$filename}";
        abort_unless(Storage::disk('public')->exists($path), 404);

        return Storage::disk('public')->response($path);
    }

    public function upload(Request $request): JsonResponse
    {
        $request->validate([
            'avatar' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ]);

        $user = $request->user();
        $previousPaths = [$user->avatar_path];
        $profile = null;

        if ($user->isJobSeeker()) {
            $profile = JobSeekerProfile::firstOrCreate(['user_id' => $user->id]);
            $previousPaths[] = $profile->avatar_path;
        }

        $path = $request->file('avatar')->store('avatars', 'public');
        if (! is_string($path) || $path === '') {
            throw new RuntimeException('Unable to store the uploaded profile photo.');
        }

        $user->update(['avatar_path' => $path]);
        $profile?->update(['avatar_path' => $path]);

        foreach (array_unique(array_filter($previousPaths)) as $previousPath) {
            if ($previousPath !== $path) {
                Storage::disk('public')->delete($previousPath);
            }
        }

        return response()->json([
            'user' => $user->fresh(),
            'profile' => $profile?->fresh(),
        ]);
    }
}
