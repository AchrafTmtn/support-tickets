<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Ticket extends Model
{
    public const STATUSES = [
        'open'        => 'Ouvert',
        'in_progress' => 'En cours',
        'resolved'    => 'Résolu',
    ];

    public const PRIORITIES = [
        'low'    => 'Basse',
        'medium' => 'Moyenne',
        'high'   => 'Haute',
    ];

    protected $fillable = [
        'title', 'description', 'status', 'priority',
        'user_id', 'assigned_to', 'category_id',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function agent(): BelongsTo
    {
        return $this->belongsTo(User::class, 'assigned_to');
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function comments(): HasMany
    {
        return $this->hasMany(Comment::class)->oldest();
    }

    public function statusLabel(): string
    {
        return self::STATUSES[$this->status] ?? $this->status;
    }

    public function statusColor(): string
    {
        return match ($this->status) {
            'open'        => 'danger',
            'in_progress' => 'warning',
            'resolved'    => 'success',
            default       => 'secondary',
        };
    }

    public function priorityLabel(): string
    {
        return self::PRIORITIES[$this->priority] ?? $this->priority;
    }

    public function priorityColor(): string
    {
        return match ($this->priority) {
            'high'   => 'danger',
            'medium' => 'primary',
            default  => 'secondary',
        };
    }
}