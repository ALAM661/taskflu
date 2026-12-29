<?php

namespace App\Http\Controllers;

use App\Models\Payment;
use App\Services\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class PaymentsController extends Controller
{
    public function __construct(private readonly PaymentService $payments) {}

    public function summary(Request $request): JsonResponse
    {
        $summary = $this->payments->summaryFor($request->user());
        $summary['next_due'] = $summary['next_due']
            ? $this->paymentResource($summary['next_due'])
            : null;

        return response()->json($summary);
    }

    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'status' => ['nullable', 'in:paid,pending,failed,overdue,refunded'],
            'payment_type' => ['nullable', 'in:classic,installment'],
            'contract_reference' => ['nullable', 'string', 'max:100'],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $page = $this->payments->paginateFor(
            $request->user(),
            $filters,
            (int) ($filters['per_page'] ?? 20)
        );

        return response()->json([
            'data' => $page->getCollection()
                ->map(fn (Payment $payment): array => $this->paymentResource($payment))
                ->values(),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ],
        ]);
    }

    public function schedules(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'contract_reference' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', 'in:paid,pending,failed,overdue,refunded'],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);
        $filters['payment_type'] = 'installment';

        $page = $this->payments->paginateFor(
            $request->user(),
            $filters,
            (int) ($filters['per_page'] ?? 50)
        );

        return response()->json([
            'data' => $page->getCollection()
                ->map(fn (Payment $payment): array => $this->paymentResource($payment))
                ->values(),
            'meta' => ['total' => $page->total()],
        ]);
    }

    public function contracts(Request $request): JsonResponse
    {
        $contracts = $this->payments->queryFor($request->user())
            ->select(['contract_reference', 'contract_label'])
            ->distinct()
            ->orderBy('contract_label')
            ->get();

        return response()->json(['data' => $contracts]);
    }

    public function createDemoData(Request $request): JsonResponse
    {
        try {
            $created = $this->payments->createDemoData($request->user());
        } catch (RuntimeException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        }

        return response()->json([
            'created' => $created,
            'message' => $created
                ? __('Données de démonstration créées. Aucun paiement réel n’a été effectué.')
                : __('Les données de démonstration sont déjà présentes.'),
        ], $created ? 201 : 200);
    }

    public function checkout(Request $request, int $payment): JsonResponse
    {
        $ownedPayment = $this->payments->findForUser($request->user(), $payment);
        if (! $ownedPayment) {
            return response()->json(['message' => __('Paiement introuvable.')], 404);
        }

        if (! in_array($ownedPayment->status, ['pending', 'overdue', 'failed'], true)) {
            return response()->json(['message' => __('Ce paiement ne peut pas être réglé.')], 409);
        }

        // Intentionnellement aucune requête Stripe n’est créée en mode local.
        return response()->json([
            'available' => false,
            'mode' => 'test',
            'message' => __('Le paiement en ligne n’est pas connecté. Aucun débit n’a été effectué.'),
        ], 409);
    }

    public function receipt(Request $request, int $payment)
    {
        $ownedPayment = $this->payments->findForUser($request->user(), $payment);
        if (! $ownedPayment || ! $this->safeReceiptPath($ownedPayment->receipt_path)) {
            return response()->json(['message' => __('Aucun reçu disponible pour ce paiement.')], 404);
        }

        $disk = Storage::disk('local');
        if (! $disk->exists($ownedPayment->receipt_path)) {
            return response()->json(['message' => __('Le reçu demandé est indisponible.')], 404);
        }

        $extension = strtolower(pathinfo($ownedPayment->receipt_path, PATHINFO_EXTENSION));
        $mimeType = match ($extension) {
            'pdf' => 'application/pdf',
            'png' => 'image/png',
            'jpg', 'jpeg' => 'image/jpeg',
            default => 'application/octet-stream',
        };

        return $disk->download(
            $ownedPayment->receipt_path,
            'Carrez-justificatif-'.$ownedPayment->getKey().'.'.$extension,
            ['Content-Type' => $mimeType]
        );
    }

    /** @return array<string, mixed> */
    private function paymentResource(Payment $payment): array
    {
        $status = $payment->status;
        if ($status === 'pending' && $payment->due_at?->isPast()) {
            $status = 'overdue';
        }

        return [
            'id' => $payment->getKey(),
            'contract_reference' => $payment->contract_reference,
            'contract_label' => $payment->contract_label,
            'payment_type' => $payment->payment_type,
            'installment_number' => $payment->installment_number,
            'installment_count' => $payment->installment_count,
            'amount' => (float) $payment->amount,
            'currency' => $payment->currency,
            'status' => $status,
            'due_at' => $payment->due_at?->toIso8601String(),
            'paid_at' => $payment->paid_at?->toIso8601String(),
            'created_at' => $payment->created_at?->toIso8601String(),
            'receipt_available' => $this->safeReceiptPath($payment->receipt_path)
                && Storage::disk('local')->exists($payment->receipt_path),
            'is_demo' => $payment->is_demo,
        ];
    }

    private function safeReceiptPath(?string $path): bool
    {
        return $path !== null
            && $path !== ''
            && ! str_contains($path, '..')
            && ! str_contains($path, "\0")
            && ! str_contains($path, '\\')
            && ! str_contains($path, ':')
            && ! str_starts_with($path, '/')
            && in_array(strtolower(pathinfo($path, PATHINFO_EXTENSION)), ['pdf', 'png', 'jpg', 'jpeg'], true);
    }
}
