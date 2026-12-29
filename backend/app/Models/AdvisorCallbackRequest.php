<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AdvisorCallbackRequest extends Model
{
    protected $fillable = [
        'user_id',
        'advisor_assignment_id',
        'requested_date',
        'time_slot',
        'status',
    ];

    protected function casts(): array
    {
        return ['requested_date' => 'date'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function advisorAssignment(): BelongsTo
    {
        return $this->belongsTo(AdvisorAssignment::class);
    }
}
