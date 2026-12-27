<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JobSeekerProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class SeekerProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        $profile = JobSeekerProfile::firstOrCreate(['user_id' => $user->id]);

        return response()->json([
            'user' => [
                ...$user->only(['id', 'name', 'email', 'role', 'status']),
                'avatar_url' => $user->avatar_url,
            ],
            'profile' => $profile,
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:255'],
            'phone' => ['nullable', 'string', 'max:30'],
            'location' => ['nullable', 'string', 'max:255', Rule::in(config('cambodia.locations', []))],
            'gender' => ['nullable', Rule::in(['male', 'female', 'other', 'prefer_not_to_say'])],
            'birth_year' => ['nullable', 'integer', 'min:1900', 'max:'.now()->year],
            'telegram' => ['nullable', 'string', 'max:255'],
            'share_phone' => ['sometimes', 'boolean'],
            'share_telegram' => ['sometimes', 'boolean'],
            'preferred_categories' => ['nullable', 'array', 'max:30'],
            'preferred_categories.*' => ['integer', 'distinct', 'exists:categories,id'],
            'headline' => ['nullable', 'string', 'max:255'],
            'bio' => ['nullable', 'string', 'max:2000'],
            'skills' => ['nullable', 'array', 'max:30'],
            'skills.*' => ['string', 'max:60'],
            'experience_years' => ['nullable', 'integer', 'min:0', 'max:60'],
            'work_experience' => ['nullable', 'array', 'max:20'],
            'work_experience.*' => ['string', 'max:500'],
            'certificates' => ['nullable', 'array', 'max:30'],
            'certificates.*' => ['string', 'max:150'],
            'languages' => ['nullable', 'array', 'max:20'],
            'languages.*' => ['string', 'max:100'],
            'availability' => ['nullable', Rule::in(['immediately', 'within_2_weeks', 'within_1_month', 'to_discuss'])],
            'employment_type' => ['nullable', Rule::in(['full_time', 'part_time', 'contract', 'internship', 'flexible'])],
            'expected_salary' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'expected_salary_min' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'expected_salary_max' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'education' => ['nullable', 'string', 'max:255'],
        ]);

        $user = $request->user();
        $profile = JobSeekerProfile::firstOrNew(['user_id' => $user->id]);

        if (array_key_exists('expected_salary_min', $validated)
            || array_key_exists('expected_salary_max', $validated)) {
            $minimum = array_key_exists('expected_salary_min', $validated)
                ? $validated['expected_salary_min']
                : ($profile->expected_salary_min ?? $profile->expected_salary);
            $maximum = array_key_exists('expected_salary_max', $validated)
                ? $validated['expected_salary_max']
                : ($profile->expected_salary_max ?? $profile->expected_salary);

            if ($minimum !== null && $maximum !== null && $maximum < $minimum) {
                return response()->json([
                    'message' => 'Maximum expected salary must be at least the minimum.',
                    'errors' => [
                        'expected_salary_max' => [
                            'Maximum expected salary must be at least the minimum.',
                        ],
                    ],
                ], 422);
            }

            $validated['expected_salary_min'] = $minimum;
            $validated['expected_salary_max'] = $maximum;
            $validated['expected_salary'] = $minimum !== null && $minimum === $maximum
                ? $minimum
                : null;
        } elseif (array_key_exists('expected_salary', $validated)) {
            $validated['expected_salary_min'] = $validated['expected_salary'];
            $validated['expected_salary_max'] = $validated['expected_salary'];
        }

        if (isset($validated['name'])) {
            $user->update(['name' => $validated['name']]);
            unset($validated['name']);
        }

        $profile->fill($validated);
        // A cleared or replaced contact must not inherit a previous opt-in.
        foreach (['phone', 'telegram'] as $field) {
            $flag = 'share_'.$field;
            if (blank($profile->$field) || ($profile->isDirty($field) && ! isset($validated[$flag]))) {
                $profile->$flag = false;
            }
        }
        $profile->save();

        return response()->json([
            'user' => [
                ...$user->fresh()->only(['id', 'name', 'email', 'role', 'status']),
                'avatar_url' => $user->avatar_url,
            ],
            'profile' => $profile,
        ]);
    }
}
