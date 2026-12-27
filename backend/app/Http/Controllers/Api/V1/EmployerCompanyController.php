<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Company;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class EmployerCompanyController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $company = Company::firstOrCreate(
            ['user_id' => $request->user()->id],
            ['name' => $request->user()->name.' Company']
        );

        return response()->json(['data' => $company]);
    }

    public function upsert(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'industry' => ['nullable', 'string', 'max:120'],
            'location' => ['nullable', 'string', 'max:255', Rule::in(config('cambodia.locations', []))],
            'website' => ['nullable', 'url', 'max:255'],
            'description' => ['nullable', 'string', 'max:3000'],
        ]);

        $company = Company::updateOrCreate(
            ['user_id' => $request->user()->id],
            $validated
        );

        return response()->json(['data' => $company]);
    }

    public function uploadLogo(Request $request): JsonResponse
    {
        $request->validate([
            'logo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ]);

        $company = Company::firstOrCreate(
            ['user_id' => $request->user()->id],
            ['name' => $request->user()->name.' Company']
        );

        if ($company->logo_path) {
            Storage::disk('public')->delete($company->logo_path);
        }

        $path = $request->file('logo')->store('logos', 'public');
        $company->update(['logo_path' => $path]);

        return response()->json(['data' => $company->fresh()]);
    }
}
