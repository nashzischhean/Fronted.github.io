<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class JobListing extends Model
{
    use HasFactory;

    protected $table = 'jobs';

    protected $appends = ['share_url'];

    public function getShareUrlAttribute(): ?string
    {
        if (! in_array($this->status, ['published', 'expired'], true)) {
            return null;
        }

        return rtrim(config('app.url'), '/').'/jobs/'.$this->id;
    }

    protected $attributes = ['status' => 'published'];

    protected $fillable = [
        'company_id',
        'category_id',
        'title',
        'slug',
        'description',
        'requirements',
        'location',
        'job_type',
        'experience_level',
        'salary_min',
        'salary_max',
        'salary_type',
        'currency',
        'status',
        'moderation_note',
        'posting_date',
        'deadline',
    ];

    protected function casts(): array
    {
        return [
            'salary_min' => 'integer',
            'salary_max' => 'integer',
            'posting_date' => 'date:Y-m-d',
            'deadline' => 'date:Y-m-d',
        ];
    }

    private static function todayInCambodia(): string
    {
        return now('Asia/Phnom_Penh')->toDateString();
    }

    // Keep moderation decisions intact. Published listings change state at
    // local midnight without a worker, and extending a deadline takes effect immediately.
    public function getStatusAttribute(?string $status): ?string
    {
        if ($status !== 'published') {
            return $status;
        }

        $today = self::todayInCambodia();
        if ($this->deadline && $this->deadline->toDateString() < $today) {
            return 'expired';
        }
        if ($this->posting_date && $this->posting_date->toDateString() > $today) {
            return 'scheduled';
        }

        return 'published';
    }

    public function scopeForStatus(Builder $query, string $status): Builder
    {
        if (! in_array($status, ['published', 'scheduled', 'expired'], true)) {
            return $query->where('status', $status);
        }

        $today = self::todayInCambodia();
        $query->where('status', 'published');
        if ($status === 'expired') {
            return $query->where('deadline', '<', $today);
        }

        $query->where(fn ($q) => $q->whereNull('deadline')->orWhere('deadline', '>=', $today));
        if ($status === 'scheduled') {
            return $query->whereDate('posting_date', '>', $today);
        }

        return $query->where(fn ($q) => $q->whereNull('posting_date')->orWhereDate('posting_date', '<=', $today));
    }

    public function company(): BelongsTo
    {
        return $this->belongsTo(Company::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function applications(): HasMany
    {
        return $this->hasMany(Application::class, 'job_id');
    }

    public function savedByUsers(): HasMany
    {
        return $this->hasMany(SavedJob::class, 'job_id');
    }
}
