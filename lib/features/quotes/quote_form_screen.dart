import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import 'models/quote_model.dart';
import 'services/quote_service.dart';

class QuoteFormScreen extends StatefulWidget {
  const QuoteFormScreen({
    super.key,
    required this.productKey,
    required this.productLabel,
    this.formId,
    required this.onBack,
    required this.onSubmitted,
    this.service,
  });

  final String productKey;
  final String productLabel;
  final int? formId;
  final VoidCallback onBack;
  final ValueChanged<QuoteModel> onSubmitted;
  final QuoteService? service;

  @override
  State<QuoteFormScreen> createState() => _QuoteFormScreenState();
}

class _QuoteFormScreenState extends State<QuoteFormScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const background = Color(0xFFF4F8FC);
  static const success = Color(0xFF059669);

  late final QuoteService _service;
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _values = {};
  final Set<String> _optionalEnabled = {};
  final Map<int, PlatformFile> _files = {};
  final ScrollController _scrollController = ScrollController();

  QuoteFormDefinition? _definition;
  String? _loadError;
  String? _stepError;
  bool _loading = true;
  bool _submitting = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? QuoteService();
    _loadForm();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadForm() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final definition = await _service.fetchForm(
        product: widget.productKey,
        formId: widget.productKey == 'autres' ? widget.formId : null,
      );
      if (!mounted) return;
      setState(() {
        _definition = definition;
        _hydrate(definition);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = _errorMessage(error);
        _loading = false;
      });
    }
  }

  void _hydrate(QuoteFormDefinition definition) {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _values.clear();
    _optionalEnabled.clear();
    _files.clear();
    _step = 0;
    _stepError = null;

    for (final section in definition.sections) {
      var enabled = !section.optional;
      for (final field in section.fields) {
        _values[field.key] = field.initialValue;
        if (field.initialValue.trim().isNotEmpty && section.optional) {
          enabled = true;
        }
        if (_usesTextController(field)) {
          _controllers[field.key] = TextEditingController(
            text: field.initialValue,
          );
        }
      }
      if (section.optional && enabled) {
        _optionalEnabled.add(section.key);
      }
    }
  }

  bool _usesTextController(QuoteFormField field) {
    if (field.type == 'checkbox') return false;
    if (field.type == 'select' && field.options.isNotEmpty) return false;
    return true;
  }

  String _errorMessage(Object error) {
    return ApiClient.instance.errorMessage(error);
  }

  List<_QuoteStep> get _steps {
    final definition = _definition;
    if (definition == null) return const [];
    final steps = <_QuoteStep>[
      for (final section in definition.sections) _QuoteStep(section: section),
      if (definition.documents.isNotEmpty)
        _QuoteStep(documents: definition.documents),
      const _QuoteStep(),
    ];
    return steps;
  }

  bool _isSectionActive(QuoteFormSection section) {
    return !section.optional || _optionalEnabled.contains(section.key);
  }

  bool _isChecked(QuoteFormField field) {
    final value = (_values[field.key] ?? '').trim().toLowerCase();
    if (field.options.contains(_values[field.key])) return true;
    return ['1', 'true', 'on', 'oui'].contains(value);
  }

  String _fieldValue(QuoteFormField field) {
    if (field.type == 'checkbox' && field.options.isEmpty) {
      return _isChecked(field) ? '1' : '';
    }
    return (_values[field.key] ?? '').trim();
  }

  String? _validateField(QuoteFormField field) {
    final value = _fieldValue(field);
    if (field.required && value.isEmpty) {
      return 'Le champ « ${field.label} » est obligatoire.';
    }
    if (value.isEmpty) return null;

    if (field.type == 'email' &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      return 'Le champ « ${field.label} » doit contenir une adresse e-mail valide.';
    }
    if (field.type == 'number' &&
        num.tryParse(value.replaceAll(',', '.')) == null) {
      return 'Le champ « ${field.label} » doit contenir un nombre valide.';
    }
    if (field.type == 'date' && DateTime.tryParse(value) == null) {
      return 'Le champ « ${field.label} » doit contenir une date valide.';
    }
    if (field.type == 'select' &&
        field.options.isNotEmpty &&
        !field.options.contains(value)) {
      return 'La valeur sélectionnée pour « ${field.label} » est invalide.';
    }
    return null;
  }

  String? _validateSection(QuoteFormSection section) {
    if (!_isSectionActive(section)) return null;
    for (final field in section.fields) {
      final error = _validateField(field);
      if (error != null) return error;
    }
    return null;
  }

  String? _validateDocuments(List<QuoteFormField> documents) {
    for (final document in documents) {
      if (document.required && !_files.containsKey(document.id)) {
        return 'Le document « ${document.label} » est obligatoire.';
      }
    }
    return null;
  }

  ({int step, String message})? _firstError() {
    final steps = _steps;
    for (var index = 0; index < steps.length; index++) {
      final step = steps[index];
      if (step.section != null) {
        final error = _validateSection(step.section!);
        if (error != null) return (step: index, message: error);
      } else if (step.documents != null) {
        final error = _validateDocuments(step.documents!);
        if (error != null) return (step: index, message: error);
      }
    }
    return null;
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _nextStep() {
    if (_submitting) return;
    final steps = _steps;
    if (_step >= steps.length - 1) return;
    final current = steps[_step];
    String? error;
    if (current.section != null) {
      error = _validateSection(current.section!);
    } else if (current.documents != null) {
      error = _validateDocuments(current.documents!);
    }
    if (error != null) {
      setState(() => _stepError = error);
      return;
    }
    setState(() {
      _stepError = null;
      _step++;
    });
    _scrollToTop();
  }

  void _previousStep() {
    if (_submitting) return;
    if (_step == 0) {
      widget.onBack();
      return;
    }
    setState(() {
      _stepError = null;
      _step--;
    });
    _scrollToTop();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final definition = _definition;
    if (definition == null) return;

    final error = _firstError();
    if (error != null) {
      setState(() {
        _step = error.step;
        _stepError = error.message;
      });
      _scrollToTop();
      return;
    }

    final fields = <String, String>{};
    for (final section in definition.sections) {
      if (!_isSectionActive(section)) continue;
      for (final field in section.fields) {
        final value = _fieldValue(field);
        if (value.isNotEmpty) fields[field.key] = value;
      }
    }

    setState(() {
      _submitting = true;
      _stepError = null;
    });

    try {
      final quote = await _service.submitQuote(
        product: definition.productKey,
        formId: definition.productKey == 'autres' ? definition.formId : null,
        fields: fields,
        files: Map<int, PlatformFile>.from(_files),
      );
      if (!mounted) return;
      widget.onSubmitted(quote);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _stepError = _errorMessage(error);
      });
      _scrollToTop();
    }
  }

  Future<void> _pickDate(QuoteFormField field) async {
    if (_submitting) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = DateTime.tryParse(_values[field.key] ?? '');
    final firstDate = DateTime(1900);
    final isBirthDate = field.name.toLowerCase().contains('naissance');
    final lastDate = isBirthDate ? today : DateTime(2100);
    var initialDate = current ?? today;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _values[field.key] = formatted;
      _controllers[field.key]?.text = formatted;
      _stepError = null;
    });
  }

  Future<void> _pickDocument(QuoteFormField document) async {
    if (_submitting) return;
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Choisir ${document.label}',
        type: FileType.custom,
        allowedExtensions: QuoteService.allowedExtensions,
      );
      if (picked == null || !mounted) return;
      final dot = picked.name.lastIndexOf('.');
      final extension = dot < 0
          ? ''
          : picked.name.substring(dot + 1).toLowerCase();
      if (!QuoteService.allowedExtensions.contains(extension)) {
        setState(() {
          _stepError =
              'Le document « ${document.label} » doit être au format PDF, JPG ou PNG.';
        });
        return;
      }
      final length = await picked.length();
      if (length != null && length > QuoteService.maxFileSize) {
        setState(() {
          _stepError =
              'Le document « ${document.label} » ne doit pas dépasser 10 Mo.';
        });
        return;
      }
      setState(() {
        _files[document.id] = picked;
        _stepError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _stepError = 'Impossible de sélectionner le fichier.');
    }
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: muted, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
    );
  }

  Widget _panel({required Widget child, EdgeInsets? padding}) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x14082B65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(20),
        child: child,
      ),
    );
  }

  Widget _buildField(QuoteFormField field) {
    final label = field.required ? '${field.label} *' : field.label;

    if (field.type == 'checkbox') {
      if (field.options.isEmpty) {
        return CheckboxListTile(
          key: ValueKey('quote_field_${field.key}'),
          value: _isChecked(field),
          onChanged: _submitting
              ? null
              : (checked) {
                  setState(() {
                    _values[field.key] = checked == true ? '1' : '';
                    _stepError = null;
                  });
                },
          title: Text(
            label,
            style: const TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          dense: true,
        );
      }
      final selected = _values[field.key] ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in field.options)
                ChoiceChip(
                  label: Text(option),
                  selected: selected == option,
                  onSelected: _submitting
                      ? null
                      : (isSelected) {
                          setState(() {
                            _values[field.key] = isSelected ? option : '';
                            _stepError = null;
                          });
                        },
                ),
            ],
          ),
        ],
      );
    }

    if (field.type == 'select' && field.options.isNotEmpty) {
      final current = _values[field.key] ?? '';
      return DropdownButtonFormField<String>(
        key: ValueKey('quote_field_${field.key}'),
        initialValue: field.options.contains(current) ? current : null,
        isExpanded: true,
        decoration: _fieldDecoration(label),
        dropdownColor: Colors.white,
        style: const TextStyle(color: dark, fontSize: 14),
        hint: const Text(
          'Sélectionnez',
          style: TextStyle(color: muted, fontSize: 14),
        ),
        items: [
          for (final option in field.options)
            DropdownMenuItem(
              value: option,
              child: Text(option, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _submitting
            ? null
            : (value) {
                setState(() {
                  _values[field.key] = value ?? '';
                  _stepError = null;
                });
              },
      );
    }

    final isDate = field.type == 'date';
    return TextFormField(
      key: ValueKey('quote_field_${field.key}'),
      controller: _controllers[field.key],
      enabled: !_submitting,
      readOnly: isDate,
      onTap: isDate ? () => _pickDate(field) : null,
      keyboardType: field.type == 'email'
          ? TextInputType.emailAddress
          : field.type == 'number'
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      onChanged: (value) {
        _values[field.key] = value;
        if (_stepError != null) {
          setState(() => _stepError = null);
        }
      },
      decoration: _fieldDecoration(label).copyWith(
        prefixIcon: isDate
            ? const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: primary,
              )
            : null,
      ),
    );
  }

  Widget _buildDocument(QuoteFormField document) {
    final file = _files[document.id];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: border),
                ),
                child: Icon(
                  file == null
                      ? Icons.description_outlined
                      : Icons.check_circle_outline,
                  color: file == null ? primary : success,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.required
                          ? '${document.label} *'
                          : document.label,
                      style: const TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      file == null
                          ? 'PDF, JPG ou PNG · 10 Mo maximum'
                          : file.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (file != null)
                IconButton(
                  tooltip: 'Supprimer le fichier',
                  onPressed: _submitting
                      ? null
                      : () {
                          setState(() {
                            _files.remove(document.id);
                            _stepError = null;
                          });
                        },
                  icon: const Icon(Icons.close, color: red, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _submitting ? null : () => _pickDocument(document),
            icon: Icon(
              file == null ? Icons.upload_file_outlined : Icons.swap_horiz,
              size: 18,
            ),
            label: Text(
              file == null ? 'Choisir un fichier' : 'Remplacer le fichier',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: primary,
              side: const BorderSide(color: border),
              minimumSize: const Size(0, 44),
            ),
          ),
        ],
      ),
    );
  }

  String _reviewValue(QuoteFormField field, String value) {
    if (field.type == 'checkbox' && field.options.isEmpty) {
      return ['1', 'true', 'on', 'oui'].contains(value.toLowerCase())
          ? 'Oui'
          : 'Non';
    }
    return value;
  }

  Widget _buildReview(QuoteFormDefinition definition) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      definition.formLabel.isNotEmpty
                          ? definition.formLabel
                          : definition.productLabel,
                      style: const TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Vérifiez vos informations avant l’envoi.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final section in definition.sections) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        section.name,
                        style: const TextStyle(
                          color: dark,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (section.optional)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _isSectionActive(section)
                              ? const Color(0xFFEAF1FC)
                              : background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          _isSectionActive(section) ? 'Complétée' : 'Ignorée',
                          style: const TextStyle(
                            color: primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (!_isSectionActive(section))
                  const Text(
                    'Section non complétée.',
                    style: TextStyle(color: muted, fontSize: 12),
                  )
                else ...[
                  for (final field in section.fields)
                    if (_fieldValue(field).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 140,
                              child: Text(
                                field.label,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _reviewValue(field, _fieldValue(field)),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: dark,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  if (!section.fields.any(
                    (field) => _fieldValue(field).isNotEmpty,
                  ))
                    const Text(
                      'Aucune information renseignée.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                ],
              ],
            ),
          ),
        ],
        if (definition.documents.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Documents justificatifs',
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                if (_files.isEmpty)
                  const Text(
                    'Aucun document joint.',
                    style: TextStyle(color: muted, fontSize: 12),
                  )
                else
                  for (final entry in _files.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.attach_file,
                            size: 16,
                            color: primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              entry.value.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: dark, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stepContent(_QuoteStep step, QuoteFormDefinition definition) {
    if (step.isReview) return _buildReview(definition);
    if (step.documents != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ajoutez les pièces demandées pour permettre l’étude de votre dossier.',
            style: TextStyle(color: muted, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 16),
          for (final document in step.documents!) _buildDocument(document),
        ],
      );
    }

    final section = step.section!;
    final active = _isSectionActive(section);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.optional) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: active,
            onChanged: _submitting
                ? null
                : (value) {
                    setState(() {
                      if (value) {
                        _optionalEnabled.add(section.key);
                      } else {
                        _optionalEnabled.remove(section.key);
                      }
                      _stepError = null;
                    });
                  },
            activeThumbColor: primary,
            title: const Text(
              'Compléter cette section',
              style: TextStyle(
                color: dark,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            subtitle: const Text(
              'Cette section est optionnelle. Vous pouvez passer à l’étape suivante sans la remplir.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ),
          const SizedBox(height: 6),
        ],
        if (!active)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: const Text(
              'Section ignorée pour cette demande. Activez l’option ci-dessus si vous souhaitez la compléter.',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          )
        else ...[
          for (var i = 0; i < section.fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _buildField(section.fields[i]),
          ],
        ],
      ],
    );
  }

  Widget _loadingState() {
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: const Column(
        children: [
          CircularProgressIndicator(color: primary),
          SizedBox(height: 16),
          Text(
            'Chargement du formulaire…',
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return _panel(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: primary, size: 44),
          const SizedBox(height: 12),
          const Text(
            'Impossible de charger le formulaire',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: dark,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _loadError ?? 'Le formulaire est temporairement indisponible.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _loadForm,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _stepErrorBox() {
    if (_stepError == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF6C9C9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: red, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _stepError!,
              style: const TextStyle(
                color: red,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navigationButtons(_QuoteStep step) {
    final isLast = step.isReview;
    final previousButton = OutlinedButton(
      onPressed: _submitting ? null : _previousStep,
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: border),
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text('Précédent'),
    );
    final nextButton = ElevatedButton(
      onPressed: _submitting ? null : (isLast ? _submit : _nextStep),
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _submitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.2,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(isLast ? 'Envoyer ma demande' : 'Continuer'),
                const SizedBox(width: 6),
                Icon(
                  isLast ? Icons.send_outlined : Icons.arrow_forward,
                  size: 18,
                ),
              ],
            ),
    );

    if (_step == 0) {
      return SizedBox(width: double.infinity, child: nextButton);
    }
    return Row(
      children: [
        Expanded(child: previousButton),
        const SizedBox(width: 12),
        Expanded(child: nextButton),
      ],
    );
  }

  Widget _loadedContent(QuoteFormDefinition definition) {
    final steps = _steps;
    final currentStep = steps[_step.clamp(0, steps.length - 1)];
    final displayTitle = definition.productKey == 'autres'
        ? (definition.formLabel.isNotEmpty
              ? definition.formLabel
              : widget.productLabel)
        : widget.productLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          displayTitle,
          style: const TextStyle(
            color: dark,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          definition.mode == 'fields'
              ? 'Complétez les informations demandées puis joignez vos documents.'
              : 'Renseignez les informations demandées pour obtenir votre devis.',
          style: const TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 20),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Étape ${_step + 1} sur ${steps.length}',
                      style: const TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    currentStep.title,
                    style: const TextStyle(
                      color: dark,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_step + 1) / steps.length,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE6EEF8),
                  color: primary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: red,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      currentStep.title,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _stepErrorBox(),
              _stepContent(currentStep, definition),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _navigationButtons(currentStep),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _submitting ? null : widget.onBack,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Retour aux produits'),
                    style: TextButton.styleFrom(foregroundColor: primary),
                  ),
                ),
                const SizedBox(height: 10),
                if (_loading)
                  _loadingState()
                else if (_loadError != null || _definition == null)
                  _errorState()
                else
                  _loadedContent(_definition!),
                const SizedBox(height: 18),
                const Text(
                  'Carrez Connect — Vos informations sont transmises de façon sécurisée.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteStep {
  const _QuoteStep({this.section, this.documents});

  final QuoteFormSection? section;
  final List<QuoteFormField>? documents;

  bool get isReview => section == null && documents == null;

  String get title {
    if (section != null) return section!.name;
    if (documents != null) return 'Documents justificatifs';
    return 'Récapitulatif';
  }
}
