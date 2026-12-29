<?php

namespace App\Services;

use App\Models\Payment;
use App\Models\PaymentCustomerLink;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class PaymentService
{
    public function customerLink(User $user): ?PaymentCustomerLink
    {
        return PaymentCustomerLink::query()->where('user_id', $user->getKey())->first();
    }

    public function queryFor(User $user): Builder
    {
        $link = $this->customerLink($user);

        return Payment::query()->where('payment_customer_link_id', $link?->getKey() ?? 0);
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
            'is_demo' => $link?->source === 'demo',
            'demo_available' => $link === null
                && app()->environment(['local', 'testing'])
                && (bool) config('payments.demo_enabled'),
        ];
    }

    /** Create explicitly marked, local-only sample data for the signed-in user. */
    public function createDemoData(User $user): bool
    {
        if (! app()->environment(['local', 'testing']) || ! config('payments.demo_enabled')) {
            throw new RuntimeException('Les données de démonstration sont désactivées hors environnement local.');
        }

        return DB::transaction(function () use ($user): bool {
            $link = PaymentCustomerLink::query()->where('user_id', $user->getKey())->lockForUpdate()->first();

            if ($link && $link->source !== 'demo') {
                throw new RuntimeException('Un compte de paiement CRM est déjà associé à cet utilisateur.');
            }

            if ($link && $link->payments()->exists()) {
                return false;
            }

            $link ??= PaymentCustomerLink::create([
                'user_id' => $user->getKey(),
                'crm_customer_reference' => 'DEMO-CUSTOMER-'.$user->getKey(),
                'source' => 'demo',
            ]);

            $now = now();
            $samples = [
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-001',
                    'contract_reference' => 'DEMO-AUTO-001',
                    'contract_label' => 'Assurance automobile — Peugeot 3008',
                    'payment_type' => 'classic',
                    'amount' => 120.00,
                    'status' => 'paid',
                    'due_at' => $now->copy()->subDays(35),
                    'paid_at' => $now->copy()->subDays(35),
                ],
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-002',
                    'contract_reference' => 'DEMO-HOME-002',
                    'contract_label' => 'Assurance habitation — Résidence principale',
                    'payment_type' => 'installment',
                    'installment_number' => 1,
                    'installment_count' => 4,
                    'amount' => 35.00,
                    'status' => 'paid',
                    'due_at' => $now->copy()->subDays(20),
                    'paid_at' => $now->copy()->subDays(20),
                ],
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-003',
                    'contract_reference' => 'DEMO-HOME-002',
                    'contract_label' => 'Assurance habitation — Résidence principale',
                    'payment_type' => 'installment',
                    'installment_number' => 2,
                    'installment_count' => 4,
                    'amount' => 35.00,
                    'status' => 'pending',
                    'due_at' => $now->copy()->addDays(8),
                ],
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-004',
                    'contract_reference' => 'DEMO-AUTO-001',
                    'contract_label' => 'Assurance automobile — Peugeot 3008',
                    'payment_type' => 'installment',
                    'installment_number' => 3,
                    'installment_count' => 4,
                    'amount' => 35.00,
                    'status' => 'overdue',
                    'due_at' => $now->copy()->subDays(4),
                ],
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-005',
                    'contract_reference' => 'DEMO-LEGAL-003',
                    'contract_label' => 'Protection juridique',
                    'payment_type' => 'classic',
                    'amount' => 22.50,
                    'status' => 'failed',
                    'due_at' => $now->copy()->subDays(2),
                ],
                [
                    'crm_payment_reference' => 'DEMO-PAY-'.$link->id.'-006',
                    'contract_reference' => 'DEMO-LEGAL-003',
                    'contract_label' => 'Protection juridique',
                    'payment_type' => 'classic',
                    'amount' => 12.00,
                    'status' => 'refunded',
                    'due_at' => $now->copy()->subDays(50),
                    'paid_at' => $now->copy()->subDays(50),
                ],
            ];

            foreach ($samples as $sample) {
                $link->payments()->create($sample + [
                    'currency' => 'EUR',
                    'is_demo' => true,
                    'metadata' => ['demo_notice' => 'Aucune transaction bancaire réelle.'],
                ]);
            }

            return true;
        });
    }
}
