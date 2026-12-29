<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>{{ $data['title'] }} - {{ $data['reference'] }}</title>
    <style>
        @page {
            margin: 0 0 64px 0;
        }

        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            font-family: "DejaVu Sans", sans-serif;
            color: #082B65;
            font-size: 10px;
            line-height: 1.45;
        }

        .top-band {
            height: 8px;
            background: #082B65;
        }

        .accent-band {
            height: 3px;
            background: #D00012;
        }

        .header {
            width: 100%;
            border-collapse: collapse;
        }

        .header td {
            padding: 22px 38px 14px 38px;
            vertical-align: middle;
        }

        .logo {
            max-width: 175px;
            max-height: 66px;
        }

        .logo-fallback {
            color: #082B65;
            font-size: 17px;
            font-weight: bold;
            letter-spacing: 1px;
        }

        .document-title {
            text-align: right;
        }

        .document-title h1 {
            margin: 0;
            color: #082B65;
            font-size: 20px;
            letter-spacing: 1px;
        }

        .document-title .subtitle {
            margin-top: 4px;
            color: #64748B;
            font-size: 9px;
        }

        .document-title .reference {
            margin-top: 7px;
            color: #D00012;
            font-size: 11px;
            font-weight: bold;
        }

        .content {
            padding: 0 38px 12px 38px;
        }

        .info-box {
            width: 100%;
            border-collapse: collapse;
            border: 1px solid #DCE5F0;
            margin-bottom: 18px;
        }

        .info-box td {
            width: 50%;
            padding: 9px 12px;
            border: 1px solid #DCE5F0;
            vertical-align: top;
        }

        .info-label {
            color: #64748B;
            font-size: 8px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }

        .info-value {
            margin-top: 2px;
            color: #082B65;
            font-size: 10px;
            font-weight: bold;
        }

        .status-pill {
            display: inline-block;
            padding: 2px 8px;
            border-radius: 10px;
            background: #EAF1FC;
            color: #1459B8;
            font-size: 8.5px;
            font-weight: bold;
        }

        .section {
            margin-bottom: 15px;
            page-break-inside: avoid;
        }

        .section-title {
            width: 100%;
            border-collapse: collapse;
            margin-bottom: 7px;
            border-bottom: 1.5px solid #1459B8;
        }

        .section-title td {
            padding: 0 0 5px 0;
            vertical-align: middle;
        }

        .section-number {
            width: 22px;
            height: 18px;
            background: #1459B8;
            color: #FFFFFF;
            text-align: center;
            font-size: 10px;
            font-weight: bold;
        }

        .section-name {
            padding-left: 8px !important;
            color: #082B65;
            font-size: 11px;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.4px;
        }

        .data {
            width: 100%;
            border-collapse: collapse;
        }

        .data td {
            padding: 5px 8px;
            border-bottom: 1px solid #EEF3F9;
            vertical-align: top;
            word-wrap: break-word;
        }

        .data td.label {
            width: 32%;
            color: #64748B;
            font-size: 9px;
        }

        .data td.value {
            color: #082B65;
            font-size: 9.5px;
            font-weight: bold;
        }

        .subsection {
            margin: 8px 0 3px 0;
            color: #1459B8;
            font-size: 9.5px;
            font-weight: bold;
        }

        .pending {
            padding: 8px 10px;
            border: 1px solid #F3D7B4;
            border-radius: 4px;
            background: #FFF8EE;
            color: #9A5B00;
            font-size: 9.5px;
            font-weight: bold;
        }

        .available {
            padding: 9px 10px;
            border: 1px solid #BFE9D5;
            border-radius: 4px;
            background: #F0FBF6;
        }

        .available .amount {
            color: #059669;
            font-size: 14px;
            font-weight: bold;
        }

        .available .label {
            color: #64748B;
            font-size: 8.5px;
            text-transform: uppercase;
            letter-spacing: 0.4px;
        }

        .muted {
            color: #64748B;
            font-size: 8.5px;
        }

        .sub-list {
            margin: 4px 0 0 0;
            padding-left: 16px;
        }

        .sub-list li {
            margin-bottom: 1px;
            color: #082B65;
            font-size: 9.5px;
            font-weight: bold;
        }
    </style>
</head>
<body>
    <div class="top-band"></div>
    <div class="accent-band"></div>

    <table class="header">
        <tr>
            <td width="45%">
                @if ($logo)
                    <img src="{{ $logo }}" class="logo" alt="Carrez Conseil Assurances">
                @else
                    <div class="logo-fallback">CARREZ CONSEIL ASSURANCES</div>
                @endif
            </td>
            <td width="55%" class="document-title">
                <h1>{{ $data['title'] }}</h1>
                <div class="subtitle">{{ $data['subtitle'] }}</div>
                <div class="reference">Référence : {{ $data['reference'] }}</div>
            </td>
        </tr>
    </table>

    <div class="content">
        <table class="info-box">
            <tr>
                <td>
                    <div class="info-label">Date de la demande</div>
                    <div class="info-value">{{ $data['created_at_label'] ?? '—' }}</div>
                </td>
                <td>
                    <div class="info-label">Statut du dossier</div>
                    <div class="info-value"><span class="status-pill">{{ $data['status'] }}</span></div>
                </td>
            </tr>
            <tr>
                <td>
                    <div class="info-label">Produit d’assurance</div>
                    <div class="info-value">{{ $data['product'] }}</div>
                </td>
                <td>
                    <div class="info-label">Espace client</div>
                    <div class="info-value">{{ $data['environment_label'] }}</div>
                </td>
            </tr>
        </table>

        @php
            $identity = $data['identity'];
            $broker = $data['broker'];
        @endphp

        <div class="section">
            <table class="section-title">
                <tr>
                    <td class="section-number">1</td>
                    <td class="section-name">Informations du demandeur</td>
                </tr>
            </table>
            <table class="data">
                <tr>
                    <td class="label">Nom et prénom</td>
                    <td class="value">{{ $identity['full_name'] !== '' ? $identity['full_name'] : 'Non renseigné' }}</td>
                </tr>
                <tr>
                    <td class="label">E-mail</td>
                    <td class="value">{{ $identity['email'] !== '' ? $identity['email'] : 'Non renseigné' }}</td>
                </tr>
                <tr>
                    <td class="label">Téléphone</td>
                    <td class="value">{{ $identity['phone'] !== '' ? $identity['phone'] : 'Non renseigné' }}</td>
                </tr>
                <tr>
                    <td class="label">Adresse</td>
                    <td class="value">{!! $identity['address'] !== '' ? nl2br(e($identity['address'])) : 'Non renseignée' !!}</td>
                </tr>
            </table>
        </div>

        <div class="section">
            <table class="section-title">
                <tr>
                    <td class="section-number">2</td>
                    <td class="section-name">Détails de la demande</td>
                </tr>
            </table>
            <table class="data">
                <tr>
                    <td class="label">Produit d’assurance</td>
                    <td class="value">{{ $data['product'] }}</td>
                </tr>
                <tr>
                    <td class="label">Formule d’assurance souhaitée</td>
                    <td class="value">{{ $data['formula'] }}</td>
                </tr>
                <tr>
                    <td class="label">Date d’effet souhaitée</td>
                    <td class="value">{{ $data['effective_date'] }}</td>
                </tr>
                @if (! empty($data['insurer']))
                    <tr>
                        <td class="label">Compagnie d’assurance</td>
                        <td class="value">{{ $data['insurer'] }}</td>
                    </tr>
                @endif
            </table>
        </div>

        <div class="section">
            <table class="section-title">
                <tr>
                    <td class="section-number">3</td>
                    <td class="section-name">Coordonnées du courtier</td>
                </tr>
            </table>
            <table class="data">
                <tr>
                    <td class="label">Nom du courtier</td>
                    <td class="value">{{ $broker['name'] }}</td>
                </tr>
                @if ($broker['address'] !== '')
                    <tr>
                        <td class="label">Adresse</td>
                        <td class="value">{!! nl2br(e($broker['address'])) !!}</td>
                    </tr>
                @endif
                @if ($broker['phone'] !== '')
                    <tr>
                        <td class="label">Téléphone</td>
                        <td class="value">{{ $broker['phone'] }}</td>
                    </tr>
                @endif
                @if ($broker['email'] !== '')
                    <tr>
                        <td class="label">E-mail</td>
                        <td class="value">{{ $broker['email'] }}</td>
                    </tr>
                @endif
            </table>
        </div>

        <div class="section">
            <table class="section-title">
                <tr>
                    <td class="section-number">4</td>
                    <td class="section-name">Proposition tarifaire et garanties</td>
                </tr>
            </table>
            @if ($data['has_proposal'])
                <div class="available">
                    <div class="label">{{ $data['tariff']['label'] }}</div>
                    <div class="amount">{{ $data['tariff']['value'] }}</div>
                </div>
                @if ($data['guarantees'] !== [])
                    <div class="subsection">Garanties</div>
                    <ul class="sub-list">
                        @foreach ($data['guarantees'] as $guarantee)
                            <li>{{ $guarantee }}</li>
                        @endforeach
                    </ul>
                @endif
            @else
                <div class="pending">{{ $data['tariff']['value'] }}</div>
            @endif
        </div>

        <div class="section">
            <table class="section-title">
                <tr>
                    <td class="section-number">5</td>
                    <td class="section-name">Informations transmises</td>
                </tr>
            </table>
            @if ($data['sections'] === [])
                <div class="muted">Aucune réponse complémentaire renseignée.</div>
            @else
                @foreach ($data['sections'] as $section)
                    <div class="subsection">{{ $section['name'] }}</div>
                    <table class="data">
                        @foreach ($section['fields'] as $field)
                            <tr>
                                <td class="label">{{ $field['label'] }}</td>
                                <td class="value">{!! nl2br(e($field['value'])) !!}</td>
                            </tr>
                        @endforeach
                    </table>
                @endforeach
            @endif

            @if ($data['attachments'] !== [])
                <div class="subsection">Pièces justificatives</div>
                <ul class="sub-list">
                    @foreach ($data['attachments'] as $attachment)
                        <li>{{ $attachment }}</li>
                    @endforeach
                </ul>
            @endif
        </div>
    </div>
</body>
</html>
