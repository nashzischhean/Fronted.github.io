<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SavedTalent;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class TalentController extends Controller
{
    private const PROFILE_COLUMNS = 'id,user_id,location,gender,birth_year,headline,bio,skills,experience_years,work_experience,certificates,languages,availability,employment_type,education,expected_salary,expected_salary_min,expected_salary_max,avatar_path,updated_at';

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'province' => ['nullable', 'string', Rule::in(config('cambodia.locations', []))],
            'skill' => ['nullable', 'string', 'max:60'],
            'salary_min' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'salary_max' => ['nullable', 'integer', 'min:0', 'max:999999999'],
            'experience_min' => ['nullable', 'integer', 'min:0', 'max:60'],
            'experience_max' => ['nullable', 'integer', 'min:0', 'max:60'],
            'sort' => ['nullable', Rule::in(['recommended', 'recent'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);

        if (isset($validated['salary_min'], $validated['salary_max'])
            && $validated['salary_min'] > $validated['salary_max']) {
            return response()->json(['message' => 'Minimum salary cannot exceed maximum salary.'], 422);
        }

        if (isset($validated['experience_min'], $validated['experience_max'])
            && $validated['experience_min'] > $validated['experience_max']) {
            return response()->json(['message' => 'Minimum experience cannot exceed maximum experience.'], 422);
        }

        $query = User::query()
            ->select('users.*')
            ->leftJoin('job_seeker_profiles as profiles', 'profiles.user_id', '=', 'users.id')
            ->with(['seekerProfile:'.self::PROFILE_COLUMNS])
            ->where('users.role', User::ROLE_JOB_SEEKER)
            ->where('users.status', User::STATUS_ACTIVE);

        if ($search = trim((string) ($validated['search'] ?? ''))) {
            $pattern = '%'.$search.'%';
            $query->where(function ($builder) use ($search, $pattern): void {
                $builder->where('users.name', 'like', $pattern)
                    ->orWhere('profiles.headline', 'like', $pattern)
                    ->orWhere('profiles.bio', 'like', $pattern)
                    ->orWhere('profiles.education', 'like', $pattern)
                    ->orWhere('profiles.location', 'like', $pattern)
                    ->orWhereRaw(
                        'JSON_SEARCH(COALESCE(profiles.skills, JSON_ARRAY()), ?, ?, NULL, ?) IS NOT NULL',
                        ['one', $pattern, '$[*]']
                    )
                    ->orWhereRaw(
                        'JSON_SEARCH(COALESCE(profiles.work_experience, JSON_ARRAY()), ?, ?, NULL, ?) IS NOT NULL',
                        ['one', $pattern, '$[*]']
                    );

                if (ctype_digit($search)) {
                    $builder->orWhere('profiles.experience_years', (int) $search);
                }
            });
        }

        if ($province = $validated['province'] ?? null) {
            $query->where('profiles.location', $province);
        }

        if ($skill = trim((string) ($validated['skill'] ?? ''))) {
            $query->whereRaw(
                'JSON_SEARCH(COALESCE(profiles.skills, JSON_ARRAY()), ?, ?, NULL, ?) IS NOT NULL',
                ['one', '%'.$skill.'%', '$[*]']
            );
        }

        if (isset($validated['salary_min'])) {
            $query->whereRaw(
                'COALESCE(profiles.expected_salary_max, profiles.expected_salary, profiles.expected_salary_min) >= ?',
                [$validated['salary_min']]
            );
        }
        if (isset($validated['salary_max'])) {
            $query->whereRaw(
                'COALESCE(profiles.expected_salary_min, profiles.expected_salary, profiles.expected_salary_max) <= ?',
                [$validated['salary_max']]
            );
        }
        if (isset($validated['experience_min'])) {
            $query->where('profiles.experience_years', '>=', $validated['experience_min']);
        }
        if (isset($validated['experience_max'])) {
            $query->where('profiles.experience_years', '<=', $validated['experience_max']);
        }

        if (($validated['sort'] ?? 'recommended') === 'recent') {
            $query->orderByDesc('profiles.updated_at')->orderByDesc('users.id');
        } else {
            $query->orderByRaw(
                "(CASE WHEN profiles.headline IS NOT NULL AND profiles.headline <> '' THEN 1 ELSE 0 END + ".
                "CASE WHEN profiles.bio IS NOT NULL AND profiles.bio <> '' THEN 1 ELSE 0 END + ".
                'CASE WHEN profiles.skills IS NOT NULL AND JSON_LENGTH(profiles.skills) > 0 THEN 1 ELSE 0 END + '.
                'CASE WHEN profiles.work_experience IS NOT NULL AND JSON_LENGTH(profiles.work_experience) > 0 THEN 1 ELSE 0 END + '.
                "CASE WHEN profiles.education IS NOT NULL AND profiles.education <> '' THEN 1 ELSE 0 END) DESC"
            )->orderByDesc('users.last_active_at')->orderByDesc('profiles.updated_at');
        }

        $candidates = $query->paginate(24)->withQueryString();
        $savedIds = SavedTalent::query()
            ->where('employer_id', $request->user()->id)
            ->whereIn('candidate_id', $candidates->getCollection()->pluck('id'))
            ->pluck('candidate_id')
            ->flip();

        $candidates->getCollection()->transform(
            fn (User $candidate): array => self::present($candidate, $savedIds->has($candidate->id))
        );

        return response()->json($candidates);
    }

    public function show(Request $request, int $talent): JsonResponse
    {
        $candidate = User::query()
            ->with(['seekerProfile:'.self::PROFILE_COLUMNS.',phone,telegram,share_phone,share_telegram'])
            ->where('role', User::ROLE_JOB_SEEKER)
            ->where('status', User::STATUS_ACTIVE)
            ->findOrFail($talent);

        $isSaved = SavedTalent::query()
            ->where('employer_id', $request->user()->id)
            ->where('candidate_id', $candidate->id)
            ->exists();

        // Only the individual profile includes contact methods the owner enabled.
        $data = self::present($candidate, $isSaved);
        $profile = $candidate->seekerProfile;
        if ($profile?->share_phone && filled($profile->phone)) {
            $data['contact']['phone'] = $profile->phone;
        }
        if ($profile?->share_telegram && filled($profile->telegram)) {
            $data['contact']['telegram'] = $profile->telegram;
        }

        return response()->json(['data' => $data])->header('Cache-Control', 'private, no-store');
    }

    public static function present(User $candidate, bool $isSaved): array
    {
        $profile = $candidate->seekerProfile;
        $activeCutoff = now()->subMinutes(15);
        $lastActiveAt = $candidate->last_active_at;

        return [
            'id' => $candidate->id,
            'name' => $candidate->name,
            'avatar_url' => $profile?->avatar_url ?? $candidate->avatar_url,
            'is_active' => $lastActiveAt !== null && $lastActiveAt->greaterThanOrEqualTo($activeCutoff),
            'last_active_at' => $lastActiveAt,
            'is_saved' => $isSaved,
            'profile' => $profile ? [
                ...$profile->only([
                    'headline', 'bio', 'education', 'location', 'gender', 'experience_years',
                    'skills', 'work_experience', 'certificates', 'languages', 'availability', 'employment_type', 'expected_salary',
                    'expected_salary_min', 'expected_salary_max', 'updated_at',
                ]),
                'age' => $profile->birth_year === null
                    ? null
                    : max(0, now()->year - $profile->birth_year),
                'avatar_url' => $profile->avatar_url ?? $candidate->avatar_url,
            ] : null,
        ];
    }
}
