<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Company;
use Illuminate\Http\JsonResponse;

class CompanyController extends Controller
{
    public function show(Company $company): JsonResponse
    {
        $company->load(['jobs' => function ($q) {
            $q->forStatus('published')->with('category:id,name,slug,icon')->latest();
        }]);

        return response()->json(['data' => $company]);
    }
}
