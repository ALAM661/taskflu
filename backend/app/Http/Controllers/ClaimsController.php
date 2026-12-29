<?php

namespace App\Http\Controllers;

use App\Models\PaymentCustomerLink;
use App\Services\Crm\CrmClaimService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use InvalidArgumentException;
use Throwable;

class ClaimsController extends Controller
{
    public function __construct(private readonly CrmClaimService $claims) {}

    public function index(Request $request): JsonResponse
    {
        $link = $this->linkFor($request);
        if (! $this->claims->trustedLink($link)) {
            return $this->emptyResponse();
        }

        try {
            $overview = $this->claims->overview($link);
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 409);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Les sinistres CRM sont temporairement indisponibles.',
            ], 503);
        }

        return response()->json($overview);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'contract_id' => ['required', 'integer', 'min:1'],
            'claim_type_id' => ['required', 'integer', 'min:1'],
            'incident_date' => ['required', 'date', 'before_or_equal:today'],
            'location' => ['required', 'string', 'max:255'],
            'description' => ['required', 'string', 'min:10', 'max:5000'],
            'attachments' => ['nullable', 'array', 'max:5'],
            'attachments.*' => ['file', 'mimes:pdf,jpg,jpeg,png', 'max:10240'],
        ], [
            'contract_id.required' => 'Sélectionnez un contrat.',
            'contract_id.integer' => 'Contrat invalide.',
            'claim_type_id.required' => 'Sélectionnez un type de sinistre.',
            'claim_type_id.integer' => 'Type de sinistre invalide.',
            'incident_date.required' => 'Indiquez la date du sinistre.',
            'incident_date.date' => 'La date du sinistre est invalide.',
            'incident_date.before_or_equal' => 'La date du sinistre ne peut pas être dans le futur.',
            'location.required' => 'Indiquez le lieu du sinistre.',
            'location.max' => 'Le lieu du sinistre ne doit pas dépasser 255 caractères.',
            'description.required' => 'Décrivez le sinistre.',
            'description.min' => 'La description du sinistre est trop courte.',
            'description.max' => 'La description du sinistre ne doit pas dépasser 5 000 caractères.',
            'attachments.array' => 'Les pièces justificatives doivent être envoyées sous forme de fichiers.',
            'attachments.max' => 'Vous pouvez joindre jusqu’à 5 pièces justificatives.',
            'attachments.*.file' => 'Une pièce justificative est invalide.',
            'attachments.*.mimes' => 'Les pièces justificatives doivent être au format PDF, JPG ou PNG.',
            'attachments.*.max' => 'Chaque pièce justificative ne doit pas dépasser 10 Mo.',
        ]);

        $link = $this->linkFor($request);
        if (! $this->claims->trustedLink($link)) {
            return response()->json([
                'message' => 'Votre dossier n’est pas encore relié à un client CRM.',
            ], 409);
        }

        $files = $request->file('attachments', []);
        if ($files instanceof UploadedFile) {
            $files = [$files];
        }
        if (! is_array($files)) {
            $files = [];
        }

        try {
            $claim = $this->claims->create(
                $link,
                (int) $validated['contract_id'],
                (int) $validated['claim_type_id'],
                (string) $validated['incident_date'],
                trim((string) $validated['location']),
                trim((string) $validated['description']),
                $files,
            );
        } catch (InvalidArgumentException $exception) {
            return response()->json(['message' => $exception->getMessage()], 422);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'message' => 'Impossible de transmettre la déclaration de sinistre au CRM pour le moment.',
            ], 503);
        }

        return response()->json([
            'message' => 'Votre déclaration de sinistre a été transmise à votre conseiller.',
            'data' => $claim,
        ], 201);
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
            'contracts' => [],
            'claim_types' => [],
            'meta' => [
                'crm_connected' => false,
                'total' => 0,
                'in_progress' => 0,
                'waiting' => 0,
                'closed' => 0,
            ],
        ]);
    }
}
