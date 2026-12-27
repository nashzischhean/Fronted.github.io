<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Resume;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;

class ResumeController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $resumes = $request->user()
            ->resumes()
            ->orderByDesc('is_default')
            ->latest()
            ->get();

        return response()->json(['data' => $resumes]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'file' => ['required', 'file', 'mimes:pdf,doc,docx', 'max:5120'],
            'is_default' => ['sometimes', 'boolean'],
        ]);

        $user = $request->user();
        $file = $request->file('file');
        $path = $file->store((string) $user->id, 'resumes');
        $isDefault = $request->has('is_default')
            ? $request->boolean('is_default')
            : ! $user->resumes()->exists();

        $resume = DB::transaction(function () use ($user, $validated, $file, $path, $isDefault): Resume {
            if ($isDefault) {
                $user->resumes()->update(['is_default' => false]);
            }

            return Resume::create([
                'user_id' => $user->id,
                'title' => $validated['title'],
                'file_path' => $path,
                'original_filename' => $file->getClientOriginalName(),
                'mime_type' => $file->getClientMimeType() ?: 'application/octet-stream',
                'file_size' => $file->getSize(),
                'is_default' => $isDefault,
            ]);
        });

        return response()->json(['data' => $resume], 201);
    }

    public function setDefault(Request $request, Resume $resume): JsonResponse
    {
        Gate::authorize('manage', $resume);

        DB::transaction(function () use ($request, $resume): void {
            $request->user()->resumes()->update(['is_default' => false]);
            $resume->update(['is_default' => true]);
        });

        return response()->json(['data' => $resume->fresh()]);
    }

    public function update(Request $request, Resume $resume): JsonResponse
    {
        Gate::authorize('manage', $resume);

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
        ]);

        $resume->update(['title' => trim($validated['title'])]);

        return response()->json(['data' => $resume->fresh()]);
    }

    public function destroy(Resume $resume): JsonResponse
    {
        Gate::authorize('manage', $resume);

        if ($resume->applications()->exists()) {
            return response()->json([
                'message' => 'Cannot delete a resume that is attached to existing job applications.',
            ], 422);
        }

        $user = $resume->user;
        $wasDefault = $resume->is_default;

        Storage::disk('resumes')->delete($resume->file_path);
        $resume->delete();

        if ($wasDefault) {
            $nextResume = $user->resumes()->latest()->first();
            if ($nextResume) {
                $nextResume->update(['is_default' => true]);
            }
        }

        return response()->json(['message' => 'Resume deleted.']);
    }
}
