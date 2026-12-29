<?php

namespace App\Http\Controllers;

use App\Models\PaymentCustomerLink;
use App\Services\Crm\CrmQuotePdfService;
use App\Services\Crm\CrmQuoteService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use InvalidArgumentException;
use Throwable;

class QuotesController extends Controller
{
    public function __construct(
        private readonly CrmQuoteService $quotes,
        private readonly CrmQuotePdfService $pdf,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $link = $this->linkFor($request);
        if (! $this->quotes->trustedLink($link)) {
            return response()->json($this->emptyOverview());
        }

        try {
            $overview = $this->quotes->overview($link);
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Les devis CRM sont temporairement indisponibles.',
            ], 503);
        }

        return response()->json($overview);
    }

    public function catalog(Request $request): JsonResponse
    {
        try {
            $link = $this->quotes->ensureLinkForUser($request->user());
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Votre dossier n’a pas pu être préparé pour le CRM.',
            ], 503);
        }

        try {
            $catalog = $this->quotes->catalog($link);
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Les produits d’assurance sont temporairement indisponibles.',
            ], 503);
        }

        return response()->json($catalog);
    }

    public function form(Request $request, string $product): JsonResponse
    {
        $formId = $request->filled('form_id') ? (int) $request->query('form_id') : null;
        if ($request->filled('form_id') && $formId < 1) {
            return response()->json(['message' => 'Formulaire d’assurance invalide.'], 422);
        }

        try {
            $link = $this->quotes->ensureLinkForUser($request->user());
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Votre dossier n’a pas pu être préparé pour le CRM.',
            ], 503);
        }

        try {
            $form = $this->quotes->form($link, $product, $formId, $request->user());
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 422);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Le formulaire de devis est temporairement indisponible.',
            ], 503);
        }

        return response()->json($form);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'product' => ['required', 'string', 'max:50'],
            'form_id' => ['nullable', 'integer', 'min:1'],
            'fields' => ['nullable'],
            'files' => ['nullable', 'array', 'max:20'],
            'files.*' => ['file', 'mimes:pdf,jpg,jpeg,png', 'max:10240'],
        ], [
            'product.required' => 'Sélectionnez un produit d’assurance.',
            'product.string' => 'Produit d’assurance invalide.',
            'form_id.integer' => 'Formulaire d’assurance invalide.',
            'files.array' => 'Les pièces justificatives doivent être envoyées sous forme de fichiers.',
            'files.max' => 'Vous pouvez joindre jusqu’à 20 pièces justificatives.',
            'files.*.file' => 'Une pièce justificative est invalide.',
            'files.*.mimes' => 'Les pièces justificatives doivent être au format PDF, JPG ou PNG.',
            'files.*.max' => 'Chaque pièce justificative ne doit pas dépasser 10 Mo.',
        ]);

        try {
            $link = $this->quotes->ensureLinkForUser($request->user());
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Votre dossier n’a pas pu être préparé pour le CRM.',
            ], 503);
        }

        $files = $request->file('files', []);
        if ($files instanceof UploadedFile) {
            $files = ['0' => $files];
        }
        if (! is_array($files)) {
            $files = [];
        }

        try {
            $quote = $this->quotes->create(
                $link,
                (string) $validated['product'],
                isset($validated['form_id']) ? (int) $validated['form_id'] : null,
                $request->input('fields'),
                $files,
                $request->user(),
            );
        } catch (InvalidArgumentException $exception) {
            $status = $exception->getCode() === 409 ? 409 : 422;

            return response()->json(['message' => $exception->getMessage()], $status);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Impossible de transmettre votre demande de devis au CRM pour le moment.',
            ], 503);
        }

        return response()->json([
            'message' => 'Votre demande de devis a été transmise à votre conseiller.',
            'data' => $quote,
        ], 201);
    }

    public function pdf(Request $request, int $quote)
    {
        return $this->pdfResponse($request, $quote, false);
    }

    public function downloadPdf(Request $request, int $quote)
    {
        return $this->pdfResponse($request, $quote, true);
    }

    private function pdfResponse(Request $request, int $quoteId, bool $download)
    {
        $link = $this->linkFor($request);
        if (! $this->quotes->trustedLink($link)) {
            return response()->json([
                'message' => 'Votre dossier n’est pas encore relié à un client CRM.',
            ], 409);
        }

        try {
            $data = $this->quotes->documentData($link, $quoteId, $request->user());
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Le devis CRM est temporairement indisponible.',
            ], 503);
        }

        if ($data === null) {
            return response()->json(['message' => 'Devis introuvable.'], 404);
        }

        try {
            $document = $this->pdf->generate($data);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Le document PDF est temporairement indisponible.',
            ], 503);
        }

        $disposition = $download ? 'attachment' : 'inline';

        return response($document['bytes'], 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => $disposition.'; filename="'.$document['filename'].'"',
            'Cache-Control' => 'private, no-store, max-age=0',
        ]);
    }

    private function linkFor(Request $request): ?PaymentCustomerLink
    {
        return PaymentCustomerLink::query()
            ->where('user_id', $request->user()->getKey())
            ->first();
    }

    /** @return array<string, mixed> */
    private function emptyOverview(): array
    {
        return [
            'data' => [],
            'meta' => [
                'crm_connected' => false,
                'total' => 0,
                'new' => 0,
                'in_progress' => 0,
                'waiting' => 0,
                'available' => 0,
                'accepted' => 0,
                'closed' => 0,
            ],
        ];
    }
}
