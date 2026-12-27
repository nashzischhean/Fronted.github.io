<?php

namespace App\Providers;

use App\Models\Application;
use App\Models\JobListing;
use App\Models\Resume;
use App\Policies\ApplicationPolicy;
use App\Policies\JobPolicy;
use App\Policies\ResumePolicy;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        Gate::policy(JobListing::class, JobPolicy::class);
        Gate::policy(Application::class, ApplicationPolicy::class);
        Gate::policy(Resume::class, ResumePolicy::class);

        // Mobile clients paste the broker token in the app without a web reset route.
        ResetPassword::toMailUsing(function ($user, string $token): MailMessage {
            $minutes = config('auth.passwords.'.config('auth.defaults.passwords').'.expire');

            return (new MailMessage)
                ->subject('Reset your JobConnect password')
                ->line('Copy this single-use code into the Forgot Password screen in JobConnect.')
                ->line($token)
                ->line("The code expires in {$minutes} minutes. Never share it with anyone.")
                ->line('If you did not request a password reset, you can ignore this email.');
        });

        RateLimiter::for('auth', function (Request $request) {
            return Limit::perMinute(20)->by($request->ip());
        });

        RateLimiter::for('api', function (Request $request) {
            return Limit::perMinute(120)->by($request->user()?->id ?: $request->ip());
        });
    }
}
