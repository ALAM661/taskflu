<?php

namespace App\Http\Controllers;

use App\Models\PaymentCustomerLink;
use App\Services\Crm\CrmDocumentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use InvalidArgumentException;
use Throwable;

class DocumentsController extends Controller
{
    public function __construct(private readonly CrmDocumentService $documents) {}

    public function index(Request $request): JsonResponse
    {
        $link = $this->linkFor($request);
        if (! $this->documents->trustedLink($link)) {
            return $this->emptyResponse();
        }

        try {
            $items = array_map(
                fn (array $document): array => $this->documents->toResource($document),
                $this->documents->documentsFor($link),
            );
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Les documents CRM sont temporairement indisponibles.',
            ], 503);
        }

        return response()->json([
            'data' => $items,
            'meta' => [
                'crm_connected' => true,
                'total' => count($items),
                'contracts' => $this->countType($items, 'Contrat'),
                'quittances' => $this->countType($items, 'Quittance'),
                'attestations' => $this->countType($items, 'Attestation'),
                'others' => $this->countType($items, 'Autre'),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'type' => ['required', 'string', Rule::in(['Contrat', 'Quittance', 'Attestation', 'Autre'])],
            'document' => ['required', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:10240'],
        ], [
            'type.required' => 'Sélectionnez un type de document.',
            'type.in' => 'Type de document invalide.',
            'document.required' => 'Sélectionnez un fichier.',
            'document.file' => 'Le document doit être un fichier.',
            'document.mimes' => 'Le document doit être au format PDF, JPG ou PNG.',
            'document.max' => 'Le document ne doit pas dépasser 10 Mo.',
        ]);

        $link = $this->linkFor($request);
        if (! $this->documents->trustedLink($link)) {
            return response()->json([
                'message' => 'Votre dossier n’est pas encore relié à un client CRM.',
            ], 409);
        }

        try {
            $document = $this->documents->upload(
                $link,
                $validated['type'],
                $request->file('document'),
            );
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Impossible d’enregistrer le document dans le CRM pour le moment.',
            ], 503);
        }

        return response()->json([
            'message' => 'Votre document a été déposé avec succès.',
            'data' => $this->documents->toResource($document),
        ], 201);
    }

    public function download(Request $request, int $lead, int $field)
    {
        $link = $this->linkFor($request);
        if (! $this->documents->trustedLink($link)) {
            return response()->json([
                'message' => 'Votre dossier n’est pas encore relié à un client CRM.',
            ], 409);
        }

        try {
            $document = $this->documents->documentForLink($link, $lead, $field);
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Le document CRM est temporairement indisponible.',
            ], 503);
        }

        return $this->fileResponse($document, false);
    }

    public function view(string $environment, int $client, int $lead, int $field)
    {
        try {
            $document = $this->documents->documentForEnvironment(
                $environment,
                $client,
                $lead,
                $field,
            );
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Le document CRM est temporairement indisponible.',
            ], 503);
        }

        return $this->fileResponse($document, true);
    }

    private function fileResponse(?array $document, bool $inline)
    {
        if ($document === null || ($document['relative_path'] ?? null) === null) {
            return response()->json(['message' => 'Document introuvable.'], 404);
        }

        $disk = Storage::disk('crm_documents_'.$document['environment']);
        $path = (string) $document['relative_path'];
        if (! $disk->exists($path)) {
            return response()->json(['message' => 'Document introuvable.'], 404);
        }

        $absolutePath = $disk->path($path);
        $fileName = basename($document['download_name']);
        $headers = [
            'Content-Type' => $document['mime_type'],
            'Cache-Control' => 'private, no-store, max-age=0',
        ];

        if ($inline) {
            return response()->file($absolutePath, $headers + [
                'Content-Disposition' => 'inline; filename="'.$fileName.'"',
            ]);
        }

        return response()->download($absolutePath, $fileName, $headers);
    }

    private function linkFor(Request $request): ?PaymentCustomerLink
    {
        return PaymentCustomerLink::query()
            ->where('user_id', $request->user()->getKey())
            ->first();
    }

    private function emptyResponse(): JsonResponse
    {
        return response()->json([
            'data' => [],
            'meta' => [
                'crm_connected' => false,
                'total' => 0,
                'contracts' => 0,
                'quittances' => 0,
                'attestations' => 0,
                'others' => 0,
            ],
        ]);
    }

    /** @param array<int, array<string, mixed>> $items */
    private function countType(array $items, string $type): int
    {
        return count(array_filter(
            $items,
            fn (array $item): bool => $item['type'] === $type,
        ));
    }
}
