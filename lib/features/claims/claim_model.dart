class ClaimAttachment {
  final String name;
  final int? fieldId;
  final String? viewUrl;

  const ClaimAttachment({required this.name, this.fieldId, this.viewUrl});

  factory ClaimAttachment.fromJson(Map<String, dynamic> json) {
    return ClaimAttachment(
      name: json['name']?.toString() ?? 'Pièce justificative',
      fieldId: _asInt(json['field_id']),
      viewUrl: json['view_url']?.toString(),
    );
  }
}

class ClaimItem {
  final int id;
  final String reference;
  final String subject;
  final String claimType;
  final int? contractId;
  final String contractLabel;
  final String status;
  final String statusCategory;
  final DateTime? incidentDate;
  final String? location;
  final String description;
  final DateTime? declaredAt;
  final List<ClaimAttachment> attachments;

  const ClaimItem({
    required this.id,
    required this.reference,
    required this.subject,
    required this.claimType,
    this.contractId,
    required this.contractLabel,
    required this.status,
    required this.statusCategory,
    this.incidentDate,
    this.location,
    required this.description,
    this.declaredAt,
    this.attachments = const [],
  });

  int get attachmentsCount => attachments.length;

  factory ClaimItem.fromJson(Map<String, dynamic> json) {
    final attachmentValues = json['attachments'];
    final attachments = attachmentValues is List
        ? attachmentValues
              .whereType<Map>()
              .map(
                (item) =>
                    ClaimAttachment.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <ClaimAttachment>[];

    return ClaimItem(
      id: _asInt(json['id']) ?? 0,
      reference: json['reference']?.toString() ?? 'SIN-',
      subject: json['subject']?.toString() ?? 'Déclaration de sinistre',
      claimType: json['claim_type']?.toString() ?? 'Sinistres',
      contractId: _asInt(json['contract_id']),
      contractLabel: json['contract_label']?.toString() ?? 'Contrat',
      status: json['status']?.toString() ?? 'Nouvelle',
      statusCategory: json['status_category']?.toString() ?? 'progress',
      incidentDate: _asDate(json['incident_date']),
      location: _asNullableString(json['location']),
      description: json['description']?.toString() ?? '',
      declaredAt: _asDate(json['declared_at']),
      attachments: attachments,
    );
  }
}

class ClaimContract {
  final int id;
  final String label;
  final String formName;
  final String? partner;
  final String reference;

  const ClaimContract({
    required this.id,
    required this.label,
    required this.formName,
    this.partner,
    required this.reference,
  });

  factory ClaimContract.fromJson(Map<String, dynamic> json) {
    return ClaimContract(
      id: _asInt(json['id']) ?? 0,
      label: json['label']?.toString() ?? 'Contrat',
      formName: json['form_name']?.toString() ?? 'Contrat',
      partner: _asNullableString(json['partner']),
      reference: json['reference']?.toString() ?? '',
    );
  }
}

class ClaimTypeOption {
  final int id;
  final String name;

  const ClaimTypeOption({required this.id, required this.name});

  factory ClaimTypeOption.fromJson(Map<String, dynamic> json) {
    return ClaimTypeOption(
      id: _asInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? 'Sinistres',
    );
  }
}

class ClaimStats {
  final int total;
  final int inProgress;
  final int waiting;
  final int closed;

  const ClaimStats({
    required this.total,
    required this.inProgress,
    required this.waiting,
    required this.closed,
  });

  factory ClaimStats.fromMeta(dynamic meta) {
    final map = meta is Map
        ? Map<String, dynamic>.from(meta)
        : const <String, dynamic>{};
    return ClaimStats(
      total: _asInt(map['total']) ?? 0,
      inProgress: _asInt(map['in_progress']) ?? 0,
      waiting: _asInt(map['waiting']) ?? 0,
      closed: _asInt(map['closed']) ?? 0,
    );
  }
}

class ClaimsResult {
  final List<ClaimItem> claims;
  final List<ClaimContract> contracts;
  final List<ClaimTypeOption> claimTypes;
  final ClaimStats stats;
  final bool crmConnected;

  const ClaimsResult({
    required this.claims,
    required this.contracts,
    required this.claimTypes,
    required this.stats,
    required this.crmConnected,
  });

  factory ClaimsResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'];
    return ClaimsResult(
      claims: _parseList(json['data'], ClaimItem.fromJson),
      contracts: _parseList(json['contracts'], ClaimContract.fromJson),
      claimTypes: _parseList(json['claim_types'], ClaimTypeOption.fromJson),
      stats: ClaimStats.fromMeta(meta),
      crmConnected: meta is Map ? meta['crm_connected'] != false : true,
    );
  }
}

List<T> _parseList<T>(
  dynamic value,
  T Function(Map<String, dynamic> json) parser,
) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map>()
      .map((item) => parser(Map<String, dynamic>.from(item)))
      .toList();
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

DateTime? _asDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
