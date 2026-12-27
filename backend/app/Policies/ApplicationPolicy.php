<?php

namespace App\Policies;

use App\Models\Application;
use App\Models\User;

class ApplicationPolicy
{
    public function view(User $user, Application $application): bool
    {
        if ($user->isAdmin()) {
            return true;
        }

        if ($application->user_id === $user->id) {
            return true;
        }

        return $user->company !== null
            && $application->job->company_id === $user->company->id;
    }

    public function updateStatus(User $user, Application $application): bool
    {
        return $user->isEmployer()
            && $user->company !== null
            && $application->job->company_id === $user->company->id;
    }
}
