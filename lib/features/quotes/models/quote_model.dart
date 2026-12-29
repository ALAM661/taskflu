class QuoteModel {
  const QuoteModel({
    this.id = 0,
    required this.reference,
    required this.product,
    this.productKey = '',
    this.formName = '',
    required this.status,
    this.statusCategory,
    this.createdAt,
    this.updatedAt,
    this.expiresAt,
    this.amount,
    this.currency = 'EUR',
  });

  final int id;
  final String reference;
  final String product;
  final String productKey;
  final String formName;
  final String status;
  final String? statusCategory;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? expiresAt;
  final num? amount;
  final String currency;

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    String value(List<String> keys, {String fallback = ''}) {
      for (final key in keys) {
        final item = json[key];
        if (item != null && item.toString().trim().isNotEmpty) {
          return item.toString().trim();
        }
      }
      return fallback;
    }

    DateTime? date(List<String> keys) {
      final raw = value(keys);
      return raw.isEmpty ? null : DateTime.tryParse(raw);
    }

    final rawAmount = json['amount'] ?? json['price'] ?? json['premium'];
    final parsedAmount = rawAmount is num
        ? rawAmount
        : num.tryParse(rawAmount?.toString().replaceAll(',', '.') ?? '');
    final status = value(['status', 'state'], fallback: 'En cours');
    final category = value(['status_category']);

    return QuoteModel(
      id: _asInt(json['id']) ?? 0,
      reference: value([
        'reference',
        'quote_reference',
        'quote_number',
        'number',
        'id',
      ], fallback: 'Devis'),
      product: value([
        'product',
        'product_name',
        'type',
        'insurance_type',
        'label',
      ], fallback: 'Assurance'),
      productKey: value(['product_key']),
      formName: value(['form_name']),
      status: status,
      statusCategory: category.isEmpty ? _deriveCategory(status) : category,
      createdAt: date(['created_at', 'requested_at', 'date']),
      updatedAt: date(['updated_at']),
      expiresAt: date(['expires_at', 'valid_until', 'validity_date']),
      amount: parsedAmount,
      currency: value(['currency'], fallback: 'EUR'),
    );
  }

  String get statusLabel {
    final normalized = status.trim().toLowerCase();
    return switch (normalized) {
      'pending' || 'in_progress' || 'in progress' || 'en_cours' => 'En cours',
      'new' || 'nouveau' => 'Nouveau',
      'waiting' || 'en_attente' || 'en attente' => 'En attente',
      'available' || 'ready' || 'quoted' || 'disponible' => 'Disponible',
      'accepted' || 'accepté' || 'accepte' => 'Accepté',
      'closed' || 'expired' || 'expiré' || 'expire' => 'Clôturé',
      _ => status,
    };
  }

  String get resolvedStatusCategory {
    final raw = statusCategory?.trim().toLowerCase();
    if (raw != null && raw.isNotEmpty) return raw;
    return _deriveCategory(status);
  }
}

String _deriveCategory(String status) {
  final normalized = status.trim().toLowerCase();
  return switch (normalized) {
    'new' || 'nouveau' => 'new',
    'waiting' || 'en_attente' || 'en attente' => 'waiting',
    'available' || 'ready' || 'quoted' || 'disponible' => 'available',
    'accepted' || 'accepté' || 'accepte' => 'accepted',
    'closed' ||
    'expired' ||
    'expiré' ||
    'expire' ||
    'clôturé' ||
    'cloture' => 'closed',
    _ => 'in_progress',
  };
}

class QuoteStats {
  const QuoteStats({
    required this.total,
    required this.newCount,
    required this.inProgress,
    required this.waiting,
    required this.available,
    required this.accepted,
    required this.closed,
  });

  final int total;
  final int newCount;
  final int inProgress;
  final int waiting;
  final int available;
  final int accepted;
  final int closed;

  factory QuoteStats.fromMeta(dynamic meta) {
    final map = meta is Map
        ? Map<String, dynamic>.from(meta)
        : const <String, dynamic>{};
    return QuoteStats(
      total: _asInt(map['total']) ?? 0,
      newCount: _asInt(map['new']) ?? 0,
      inProgress: _asInt(map['in_progress']) ?? 0,
      waiting: _asInt(map['waiting']) ?? 0,
      available: _asInt(map['available']) ?? 0,
      accepted: _asInt(map['accepted']) ?? 0,
      closed: _asInt(map['closed']) ?? 0,
    );
  }
}

class QuoteOverview {
  const QuoteOverview({
    required this.quotes,
    required this.stats,
    required this.crmConnected,
  });

  final List<QuoteModel> quotes;
  final QuoteStats stats;
  final bool crmConnected;

  factory QuoteOverview.fromJson(Map<String, dynamic> json) {
    final values = json['data'];
    final quotes = values is List
        ? values
              .whereType<Map>()
              .map(
                (item) => QuoteModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <QuoteModel>[];
    final meta = json['meta'];
    return QuoteOverview(
      quotes: quotes,
      stats: QuoteStats.fromMeta(meta),
      crmConnected: meta is Map ? meta['crm_connected'] != false : true,
    );
  }
}

class QuoteIdentity {
  const QuoteIdentity({
    this.fullName = '',
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.civilite = '',
    this.address = '',
    this.zipcode = '',
    this.birthDate = '',
    this.profession = '',
  });

  final String fullName;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String civilite;
  final String address;
  final String zipcode;
  final String birthDate;
  final String profession;

  factory QuoteIdentity.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key]?.toString().trim() ?? '';
    return QuoteIdentity(
      fullName: read('full_name'),
      firstName: read('first_name'),
      lastName: read('last_name'),
      email: read('email'),
      phone: read('phone'),
      civilite: read('civilite'),
      address: read('address'),
      zipcode: read('zipcode'),
      birthDate: read('birth_date'),
      profession: read('profession'),
    );
  }
}

class QuoteProductOption {
  const QuoteProductOption({
    required this.formId,
    required this.name,
    required this.label,
  });

  final int formId;
  final String name;
  final String label;

  factory QuoteProductOption.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? '';
    return QuoteProductOption(
      formId: _asInt(json['form_id']) ?? 0,
      name: name,
      label: json['label']?.toString() ?? name,
    );
  }
}

class QuoteProduct {
  const QuoteProduct({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.available,
    this.formId,
    this.formName,
    this.options = const [],
  });

  final String key;
  final String label;
  final String subtitle;
  final bool available;
  final int? formId;
  final String? formName;
  final List<QuoteProductOption> options;

  factory QuoteProduct.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions
              .whereType<Map>()
              .map(
                (item) => QuoteProductOption.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <QuoteProductOption>[];
    return QuoteProduct(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Assurance',
      subtitle: json['subtitle']?.toString() ?? '',
      available: json['available'] == true,
      formId: _asInt(json['form_id']),
      formName: _asNullableString(json['form_name']),
      options: options,
    );
  }
}

class QuoteCatalog {
  const QuoteCatalog({
    required this.products,
    required this.client,
    required this.crmConnected,
    this.environment = 'maroc',
  });

  final List<QuoteProduct> products;
  final QuoteIdentity client;
  final bool crmConnected;
  final String environment;

  factory QuoteCatalog.fromJson(Map<String, dynamic> json) {
    final data = _asMap(json['data']);
    final values = data['products'];
    final products = values is List
        ? values
              .whereType<Map>()
              .map(
                (item) =>
                    QuoteProduct.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <QuoteProduct>[];
    final meta = _asMap(json['meta']);
    return QuoteCatalog(
      products: products,
      client: QuoteIdentity.fromJson(_asMap(data['client'])),
      crmConnected: meta['crm_connected'] != false,
      environment: meta['environment']?.toString() ?? 'maroc',
    );
  }
}

class QuoteFormField {
  const QuoteFormField({
    required this.key,
    required this.id,
    required this.source,
    required this.name,
    required this.label,
    required this.type,
    required this.required,
    this.options = const [],
    this.initialValue = '',
  });

  final String key;
  final int id;
  final String source;
  final String name;
  final String label;
  final String type;
  final bool required;
  final List<String> options;
  final String initialValue;

  factory QuoteFormField.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions.map((item) => item.toString()).toList()
        : <String>[];
    final name = json['name']?.toString() ?? '';
    return QuoteFormField(
      key: json['key']?.toString() ?? 'field:${json['id'] ?? ''}',
      id: _asInt(json['id']) ?? 0,
      source: json['source']?.toString() ?? 'ddc',
      name: name,
      label: json['label']?.toString() ?? name,
      type: json['type']?.toString() ?? 'text',
      required: json['required'] == true,
      options: options,
      initialValue: json['value']?.toString() ?? '',
    );
  }
}

class QuoteFormSection {
  const QuoteFormSection({
    required this.key,
    this.id,
    required this.name,
    required this.optional,
    required this.fields,
  });

  final String key;
  final int? id;
  final String name;
  final bool optional;
  final List<QuoteFormField> fields;

  factory QuoteFormSection.fromJson(Map<String, dynamic> json) {
    final values = json['fields'];
    final fields = values is List
        ? values
              .whereType<Map>()
              .map(
                (item) =>
                    QuoteFormField.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <QuoteFormField>[];
    return QuoteFormSection(
      key: json['key']?.toString() ?? '',
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      optional: json['optional'] == true,
      fields: fields,
    );
  }
}

class QuoteFormDefinition {
  const QuoteFormDefinition({
    required this.productKey,
    required this.productLabel,
    required this.formId,
    required this.formName,
    required this.formLabel,
    required this.mode,
    required this.sections,
    required this.documents,
    required this.identity,
    this.environment = 'maroc',
  });

  final String productKey;
  final String productLabel;
  final int formId;
  final String formName;
  final String formLabel;
  final String mode;
  final List<QuoteFormSection> sections;
  final List<QuoteFormField> documents;
  final QuoteIdentity identity;
  final String environment;

  factory QuoteFormDefinition.fromJson(Map<String, dynamic> json) {
    final product = _asMap(json['product']);
    final form = _asMap(json['form']);
    final sectionValues = json['sections'];
    final sections = sectionValues is List
        ? sectionValues
              .whereType<Map>()
              .map(
                (item) =>
                    QuoteFormSection.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <QuoteFormSection>[];
    final documentValues = json['documents'];
    final documents = documentValues is List
        ? documentValues
              .whereType<Map>()
              .map(
                (item) =>
                    QuoteFormField.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <QuoteFormField>[];
    return QuoteFormDefinition(
      productKey: product['key']?.toString() ?? '',
      productLabel: product['label']?.toString() ?? 'Assurance',
      formId: _asInt(form['id']) ?? 0,
      formName: form['name']?.toString() ?? '',
      formLabel: form['label']?.toString() ?? form['name']?.toString() ?? '',
      mode: form['mode']?.toString() ?? 'ddc',
      sections: sections,
      documents: documents,
      identity: QuoteIdentity.fromJson(_asMap(json['identity'])),
      environment: json['environment']?.toString() ?? 'maroc',
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) {
  return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
