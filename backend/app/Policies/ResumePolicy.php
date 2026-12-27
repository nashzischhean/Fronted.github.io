<?php

namespace App\Policies;

use App\Models\Application;
use App\Models\Resume;
use App\Models\User;

class ResumePolicy
{
    public function download(User $user, Resume $resume): bool
    {
        if ($user->isAdmin() || $resume->user_id === $user->id) {
            return true;
        }

        if (! $user->isEmployer() || ! $user->company) {
            return false;
        }

        return Application::query()
            ->where('resume_id', $resume->id)
            ->whereHas('job', fn ($q) => $q->where('company_id', $user->company->id))
            ->exists();
    }

    public function manage(User $user, Resume $resume): bool
    {
        return $resume->user_id === $user->id;
    }
}
