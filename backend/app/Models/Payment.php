<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Payment extends Model
{
    protected $fillable = [
        'payment_customer_link_id',
        'crm_payment_reference',
        'contract_reference',
        'contract_label',
        'payment_type',
        'installment_number',
        'installment_count',
        'amount',
        'currency',
        'status',
        'due_at',
        'paid_at',
        'receipt_path',
        'stripe_payment_intent_id',
        'metadata',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'due_at' => 'datetime',
            'paid_at' => 'datetime',
            'metadata' => 'array',
        ];
    }

    public function customerLink(): BelongsTo
    {
        return $this->belongsTo(PaymentCustomerLink::class, 'payment_customer_link_id');
    }
}
