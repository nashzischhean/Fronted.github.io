<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Resume;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ResumeDownloadController extends Controller
{
    public function download(Resume $resume): StreamedResponse
    {
        Gate::authorize('download', $resume);

        if (! Storage::disk('resumes')->exists($resume->file_path)) {
            abort(404, 'Resume file not found.');
        }

        return Storage::disk('resumes')->download(
            $resume->file_path,
            $resume->original_filename
        );
    }
}
