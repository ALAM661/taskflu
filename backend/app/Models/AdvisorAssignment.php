<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AdvisorAssignment extends Model
{
    protected $fillable = [
        'user_id',
        'full_name',
        'title',
        'email',
        'phone',
        'whatsapp',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
