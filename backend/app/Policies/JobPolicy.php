<?php

namespace App\Policies;

use App\Models\JobListing;
use App\Models\User;

class JobPolicy
{
    public function view(?User $user, JobListing $job): bool
    {
        // Saved links to past listings can still explain why applications closed.
        if (in_array($job->status, ['published', 'expired'], true)) {
            return true;
        }

        if (! $user) {
            return false;
        }

        return $user->isAdmin() || ($user->company && $user->company->id === $job->company_id);
    }

    public function update(User $user, JobListing $job): bool
    {
        return $user->company !== null && $user->company->id === $job->company_id;
    }

    public function delete(User $user, JobListing $job): bool
    {
        return $user->isAdmin() || ($user->company !== null && $user->company->id === $job->company_id);
    }
}
