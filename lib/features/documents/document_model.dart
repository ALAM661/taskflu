class DocumentItem {
  final String id;
  final String name;
  final String type;
  final String reference;
  final DateTime addedDate;
  final String size;
  final int? leadId;
  final int? fieldId;
  final String? viewUrl;
  final String? downloadName;
  final String? mimeType;
  final bool downloadAvailable;

  const DocumentItem({
    required this.id,
    required this.name,
    required this.type,
    required this.reference,
    required this.addedDate,
    required this.size,
    this.leadId,
    this.fieldId,
    this.viewUrl,
    this.downloadName,
    this.mimeType,
    this.downloadAvailable = true,
  });

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final idParts = id.split(':');
    final leadId = _asInt(json['lead_id']) ??
        (idParts.length == 2 ? int.tryParse(idParts.first) : null);
    final fieldId = _asInt(json['field_id']) ??
        (idParts.length == 2 ? int.tryParse(idParts.last) : null);

    return DocumentItem(
      id: id,
      name: json['name']?.toString() ?? 'Document',
      type: json['type']?.toString() ?? 'Autre',
      reference: json['reference']?.toString() ?? '',
      addedDate: DateTime.tryParse(json['added_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      size: json['size']?.toString() ?? '—',
      leadId: leadId,
      fieldId: fieldId,
      viewUrl: json['view_url']?.toString(),
      downloadName: json['download_name']?.toString(),
      mimeType: json['mime_type']?.toString(),
      downloadAvailable: json['download_available'] != false,
    );
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

class DocumentsResult {
  final List<DocumentItem> documents;
  final bool crmConnected;

  const DocumentsResult({
    required this.documents,
    required this.crmConnected,
  });
}
