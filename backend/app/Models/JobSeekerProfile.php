<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class JobSeekerProfile extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'phone',
        'location',
        'gender',
        'birth_year',
        'telegram',
        'share_phone',
        'share_telegram',
        'preferred_categories',
        'headline',
        'bio',
        'skills',
        'experience_years',
        'work_experience',
        'certificates',
        'languages',
        'availability',
        'employment_type',
        'education',
        'expected_salary',
        'expected_salary_min',
        'expected_salary_max',
        'avatar_path',
    ];

    protected $appends = ['avatar_url'];

    protected $hidden = ['avatar_path'];

    protected function casts(): array
    {
        return [
            'share_phone' => 'boolean',
            'share_telegram' => 'boolean',
            'skills' => 'array',
            'work_experience' => 'array',
            'certificates' => 'array',
            'languages' => 'array',
            'preferred_categories' => 'array',
            'experience_years' => 'integer',
            'expected_salary' => 'integer',
            'expected_salary_min' => 'integer',
            'expected_salary_max' => 'integer',
            'birth_year' => 'integer',
        ];
    }

    public function getAvatarUrlAttribute(): ?string
    {
        return $this->avatar_path
            ? route('profile-images.show', [
                'filename' => basename($this->avatar_path),
            ])
            : null;
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
