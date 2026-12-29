<?php

namespace App\Services\Crm;

use Dompdf\Dompdf;
use Dompdf\Options;
use Illuminate\Support\Str;
use RuntimeException;

class CrmQuotePdfService
{
    /** @param array<string, mixed> $data */
    public function generate(array $data): array
    {
        $options = new Options;
        $options->setIsRemoteEnabled(false);
        $options->setIsHtml5ParserEnabled(true);
        $options->setDefaultFont('DejaVu Sans');
        $options->setChroot(base_path());

        $dompdf = new Dompdf($options);
        $dompdf->setPaper('A4', 'portrait');
        $dompdf->setCallbacks([
            [
                'event' => 'end_document',
                'f' => function (int $pageNumber, int $pageCount, $canvas, $fontMetrics) use ($data): void {
                    $font = $fontMetrics->getFont('DejaVu Sans', 'normal');
                    $grey = [0.39, 0.45, 0.55];
                    $canvas->line(38, 797, 557, 797, [0.86, 0.9, 0.94], 0.8);
                    $canvas->text(
                        40,
                        808,
                        'Carrez Conseil Assurances - Document genere le '
                            .(string) ($data['generated_at_label'] ?? ''),
                        $font,
                        7.5,
                        $grey,
                    );
                    $canvas->text(
                        472,
                        808,
                        'Page '.$pageNumber.' / '.$pageCount,
                        $font,
                        7.5,
                        $grey,
                    );
                },
            ],
        ]);

        $html = view('pdf.quote', [
            'data' => $data,
            'logo' => $this->logoDataUri(),
        ])->render();

        $dompdf->loadHtml($html, 'UTF-8');
        $dompdf->render();
        $bytes = $dompdf->output();

        if (! is_string($bytes) || $bytes === '' || ! str_starts_with($bytes, '%PDF')) {
            throw new RuntimeException('Le document PDF n’a pas pu être généré.');
        }

        return [
            'bytes' => $bytes,
            'filename' => $this->filename($data),
        ];
    }

    private function logoDataUri(): ?string
    {
        $path = base_path('../assets/logos/carrez_logo.png');
        if (! is_file($path)) {
            return null;
        }

        $contents = file_get_contents($path);
        if ($contents === false || $contents === '') {
            return null;
        }

        return 'data:image/png;base64,'.base64_encode($contents);
    }

    /** @param array<string, mixed> $data */
    private function filename(array $data): string
    {
        $reference = preg_replace(
            '/[^A-Za-z0-9_-]+/',
            '-',
            Str::ascii((string) ($data['reference'] ?? 'devis')),
        ) ?? 'devis';
        $reference = trim($reference, '-') ?: 'devis';
        $prefix = ! empty($data['has_proposal'])
            ? 'Carrez-Devis-'
            : 'Carrez-Demande-de-devis-';

        return $prefix.$reference.'.pdf';
    }
}
