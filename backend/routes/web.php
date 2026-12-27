<?php

use App\Models\JobListing;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/jobs/{job}', function (JobListing $job) {
    abort_unless(in_array($job->status, ['published', 'expired'], true), 404);
    $job->load('company');

    return view('jobs.show', ['job' => $job]);
})->whereNumber('job');
