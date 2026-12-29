<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Crypt;

class FaceCredential extends Model
{
    protected $fillable = ['user_id', 'encrypted_data', 'last_used_at'];

    protected function casts(): array
    {
        return ['last_used_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return array{embedding: list<float>, enrolled_at: string, metrics: array<string, mixed>} */
    public function reference(): array
    {
        return json_decode(Crypt::decryptString($this->encrypted_data), true, flags: JSON_THROW_ON_ERROR);
    }

    /** @return list<float> */
    public function embedding(): array
    {
        return $this->reference()['embedding'];
    }
}
