<?php

use App\Http\Controllers\Api\V1\Admin\AdminCategoryController;
use App\Http\Controllers\Api\V1\Admin\AdminCompanyController;
use App\Http\Controllers\Api\V1\Admin\AdminJobController;
use App\Http\Controllers\Api\V1\Admin\AdminReportController;
use App\Http\Controllers\Api\V1\Admin\AdminStatsController;
use App\Http\Controllers\Api\V1\Admin\AdminUserController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\CompanyController;
use App\Http\Controllers\Api\V1\EmployerApplicationController;
use App\Http\Controllers\Api\V1\EmployerCompanyController;
use App\Http\Controllers\Api\V1\EmployerJobController;
use App\Http\Controllers\Api\V1\JobController;
use App\Http\Controllers\Api\V1\LocationController;
use App\Http\Controllers\Api\V1\MessageController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\ProfileAvatarController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\ResumeController;
use App\Http\Controllers\Api\V1\ResumeDownloadController;
use App\Http\Controllers\Api\V1\SavedJobController;
use App\Http\Controllers\Api\V1\SavedTalentController;
use App\Http\Controllers\Api\V1\SeekerApplicationController;
use App\Http\Controllers\Api\V1\SeekerProfileController;
use App\Http\Controllers\Api\V1\TalentController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\V1\FeedbackController;

Route::prefix('v1')->group(function (): void {
    // Public auth endpoints
    Route::middleware('throttle:auth')->prefix('auth')->group(function (): void {
        Route::post('/register', [AuthController::class, 'register']);
        Route::post('/login', [AuthController::class, 'login']);
        Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
        Route::post('/reset-password', [AuthController::class, 'resetPassword']);
    });

    // Public discovery endpoints
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::get('/locations', [LocationController::class, 'index']);
    Route::get('/jobs', [JobController::class, 'index']);
    Route::get('/jobs/{job}', [JobController::class, 'show']);
    Route::get('/companies/{company}', [CompanyController::class, 'show']);
    Route::get('/profile-images/{filename}', [ProfileAvatarController::class, 'show'])
        ->where('filename', '[A-Za-z0-9][A-Za-z0-9._-]*')
        ->name('profile-images.show');

    // Authenticated endpoints
    Route::middleware(['auth:sanctum', 'active', 'throttle:api'])->group(function (): void {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::post('/profile/avatar', [ProfileAvatarController::class, 'upload']);

        // Shared authenticated actions
        Route::get('/resumes/{resume}/download', [ResumeDownloadController::class, 'download']);
        Route::get('/messages/conversations', [MessageController::class, 'conversations']);
        Route::post('/messages/conversations', [MessageController::class, 'startConversation']);
        Route::get('/messages/{user}', [MessageController::class, 'thread']);
        Route::post('/messages', [MessageController::class, 'store']);
        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::patch('/notifications/read-all', [NotificationController::class, 'markAllRead']);
        Route::patch('/notifications/{notification}/read', [NotificationController::class, 'markRead']);
        Route::post('/reports', [ReportController::class, 'store']);
        Route::middleware('role:job_seeker,employer')->post('/feedback', [FeedbackController::class, 'store']);

        // Signed-in members can browse talent; contact details remain opt-in.
        Route::middleware('role:job_seeker,employer,admin')->group(function (): void {
            Route::get('/talents', [TalentController::class, 'index']);
            Route::get('/talents/{talent}', [TalentController::class, 'show'])->whereNumber('talent');
            Route::get('/saved-talents', [SavedTalentController::class, 'index']);
            Route::post('/saved-talents', [SavedTalentController::class, 'store']);
            Route::delete('/saved-talents/{candidate}', [SavedTalentController::class, 'destroy'])->whereNumber('candidate');
        });

        // Job Seeker endpoints
        Route::middleware('role:job_seeker')->group(function (): void {
            Route::get('/seeker/profile', [SeekerProfileController::class, 'show']);
            Route::put('/seeker/profile', [SeekerProfileController::class, 'update']);
            Route::post('/seeker/profile/avatar', [ProfileAvatarController::class, 'upload']);

            Route::get('/resumes', [ResumeController::class, 'index']);
            Route::post('/resumes', [ResumeController::class, 'store']);
            Route::patch('/resumes/{resume}', [ResumeController::class, 'update']);
            Route::patch('/resumes/{resume}/default', [ResumeController::class, 'setDefault']);
            Route::delete('/resumes/{resume}', [ResumeController::class, 'destroy']);

            Route::get('/saved-jobs', [SavedJobController::class, 'index']);
            Route::post('/jobs/{job}/save', [SavedJobController::class, 'store']);
            Route::delete('/jobs/{job}/save', [SavedJobController::class, 'destroy']);

            Route::get('/applications', [SeekerApplicationController::class, 'index']);
            Route::patch('/applications/{application}/withdraw', [SeekerApplicationController::class, 'withdraw']);
            Route::post('/jobs/{job}/apply', [SeekerApplicationController::class, 'store']);
            Route::get('/applications/{application}', [SeekerApplicationController::class, 'show']);
        });

        // Employer endpoints
        Route::middleware('role:employer')->prefix('employer')->group(function (): void {
            Route::get('/company', [EmployerCompanyController::class, 'show']);
            Route::post('/company', [EmployerCompanyController::class, 'upsert']);
            Route::put('/company', [EmployerCompanyController::class, 'upsert']);
            Route::post('/company/logo', [EmployerCompanyController::class, 'uploadLogo']);

            Route::get('/jobs', [EmployerJobController::class, 'index']);
            Route::post('/jobs', [EmployerJobController::class, 'store']);
            Route::get('/jobs/{job}', [EmployerJobController::class, 'show']);
            Route::put('/jobs/{job}', [EmployerJobController::class, 'update']);
            Route::patch('/jobs/{job}/status', [EmployerJobController::class, 'updateStatus']);
            Route::delete('/jobs/{job}', [EmployerJobController::class, 'destroy']);

            Route::get('/applications', [EmployerApplicationController::class, 'allForCompany']);
            Route::get('/jobs/{job}/applications', [EmployerApplicationController::class, 'index']);
            Route::get('/applications/{application}', [EmployerApplicationController::class, 'show']);
            Route::patch('/applications/{application}/status', [EmployerApplicationController::class, 'updateStatus']);
        });

        // Admin endpoints
        Route::middleware('role:admin')->prefix('admin')->group(function (): void {
            Route::get('/stats', [AdminStatsController::class, 'index']);
            Route::get('/feedback', [FeedbackController::class, 'index']);
            Route::patch('/feedback/{feedback}', [FeedbackController::class, 'update']);
            Route::get('/users', [AdminUserController::class, 'index']);
            Route::get('/users/{user}', [AdminUserController::class, 'show'])->whereNumber('user');
            Route::patch('/users/{user}/status', [AdminUserController::class, 'updateStatus']);

            Route::get('/companies', [AdminCompanyController::class, 'index']);
            Route::patch('/companies/{company}/verify', [AdminCompanyController::class, 'updateVerification']);

            Route::get('/categories', [AdminCategoryController::class, 'index']);
            Route::post('/categories', [AdminCategoryController::class, 'store']);
            Route::put('/categories/{category}', [AdminCategoryController::class, 'update']);
            Route::delete('/categories/{category}', [AdminCategoryController::class, 'destroy']);

            Route::get('/jobs', [AdminJobController::class, 'index']);
            Route::patch('/jobs/{job}/moderate', [AdminJobController::class, 'moderate']);
            Route::delete('/jobs/{job}', [AdminJobController::class, 'destroy']);

            Route::get('/reports', [AdminReportController::class, 'index']);
            Route::patch('/reports/{report}', [AdminReportController::class, 'update']);
        });
    });
});

