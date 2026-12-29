<?php

namespace App\Services;

use App\Models\Payment;
use App\Models\PaymentCustomerLink;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\LengthAwarePaginator;

class PaymentService
{
    public function customerLink(User $user): ?PaymentCustomerLink
    {
        return PaymentCustomerLink::query()->where('user_id', $user->getKey())->first();
    }

    public function queryFor(User $user): Builder
    {
        $link = $this->customerLink($user);
        if (! $this->crmConnected($link)) {
            return Payment::query()->whereRaw('1 = 0');
        }

        return Payment::query()->where('payment_customer_link_id', $link->getKey());
    }

    public function findForUser(User $user, int $paymentId): ?Payment
    {
        return $this->queryFor($user)->whereKey($paymentId)->first();
    }

    public function paginateFor(User $user, array $filters, int $perPage = 20): LengthAwarePaginator
    {
        $query = $this->queryFor($user);

        if (($filters['status'] ?? null) === 'overdue') {
            $query->where(function (Builder $statusQuery): void {
                $statusQuery->where('status', 'overdue')
                    ->orWhere(function (Builder $pending): void {
                        $pending->where('status', 'pending')
                            ->whereNotNull('due_at')
                            ->where('due_at', '<', now());
                    });
            });
        } elseif (($filters['status'] ?? null) === 'pending') {
            $query->where('status', 'pending')
                ->where(function (Builder $pending): void {
                    $pending->whereNull('due_at')->orWhere('due_at', '>=', now());
                });
        } elseif (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['payment_type'])) {
            $query->where('payment_type', $filters['payment_type']);
        }

        if (! empty($filters['contract_reference'])) {
            $query->where('contract_reference', $filters['contract_reference']);
        }

        if (! empty($filters['from'])) {
            $query->where(function (Builder $dateQuery) use ($filters): void {
                $dateQuery->whereDate('paid_at', '>=', $filters['from'])
                    ->orWhere(function (Builder $createdQuery) use ($filters): void {
                        $createdQuery->whereNull('paid_at')
                            ->whereDate('created_at', '>=', $filters['from']);
                    });
            });
        }

        if (! empty($filters['to'])) {
            $query->where(function (Builder $dateQuery) use ($filters): void {
                $dateQuery->whereDate('paid_at', '<=', $filters['to'])
                    ->orWhere(function (Builder $createdQuery) use ($filters): void {
                        $createdQuery->whereNull('paid_at')
                            ->whereDate('created_at', '<=', $filters['to']);
                    });
            });
        }

        return $query->orderByRaw('COALESCE(paid_at, created_at) DESC')
            ->paginate($perPage)
            ->withQueryString();
    }

    /** @return array<string, mixed> */
    public function summaryFor(User $user): array
    {
        $link = $this->customerLink($user);
        if (! $this->crmConnected($link)) {
            return [
                'crm_connected' => false,
                'total_paid' => null,
                'total_refunded' => null,
                'remaining' => null,
                'next_due' => null,
                'overdue_count' => null,
                'installment_count' => null,
                'payment_count' => 0,
            ];
        }

        $payments = $this->queryFor($user);
        $paidAmount = (float) (clone $payments)->where('status', 'paid')->sum('amount');
        $refundedAmount = (float) (clone $payments)->where('status', 'refunded')->sum('amount');
        $remainingAmount = (float) (clone $payments)
            ->whereIn('status', ['pending', 'overdue', 'failed'])
            ->sum('amount');
        $nextPayment = (clone $payments)
            ->where('status', 'pending')
            ->whereNotNull('due_at')
            ->where('due_at', '>=', now())
            ->orderBy('due_at')
            ->first();
        $overdueCount = (clone $payments)
            ->where(function (Builder $query): void {
                $query->where('status', 'overdue')
                    ->orWhere(function (Builder $pending): void {
                        $pending->where('status', 'pending')
                            ->whereNotNull('due_at')
                            ->where('due_at', '<', now());
                    });
            })
            ->count();

        return [
            // Refunded entries are terminal states, so they are excluded from paid already.
            'total_paid' => round($paidAmount, 2),
            'total_refunded' => round($refundedAmount, 2),
            'remaining' => round($remainingAmount, 2),
            'next_due' => $nextPayment,
            'overdue_count' => $overdueCount,
            'installment_count' => (clone $payments)->where('payment_type', 'installment')->count(),
            'payment_count' => (clone $payments)->count(),
            'crm_connected' => true,
        ];
    }

    public function crmConnected(?PaymentCustomerLink $link): bool
    {
        return $link !== null
            && in_array($link->source, ['crm', 'carrez_pay_manager'], true);
    }
}
