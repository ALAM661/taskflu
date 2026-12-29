import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'document_model.dart';
import 'document_service.dart';

class DocumentsScreen extends StatefulWidget {
  final bool embedded;

  const DocumentsScreen({super.key, this.embedded = false});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFDCEBFA);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  static const int pageSize = 5;

  final DocumentService _service = DocumentService();

  late Future<DocumentsResult> documentsFuture;

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _typeFilter = 'Tous';
  String _categoryFilter = 'Tous';
  String _sortOrder = 'desc';
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    documentsFuture = _service.fetchDocuments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setSearchQuery(String value) {
    setState(() {
      _searchQuery = value;
      _currentPage = 1;
    });
  }

  void _setTypeFilter(String value) {
    setState(() {
      _typeFilter = value;
      _currentPage = 1;
    });
  }

  void _setCategoryFilter(String value) {
    setState(() {
      _categoryFilter = value;
      _currentPage = 1;
    });
  }

  void _setSortOrder(String value) {
    setState(() {
      _sortOrder = value;
    });
  }

  String _categoryOf(DocumentItem document) {
    switch (document.type) {
      case 'Contrat':
        return 'Contrats';
      case 'Quittance':
        return 'Quittances';
      default:
        return 'Autres';
    }
  }

  List<DocumentItem> _filterDocuments(List<DocumentItem> documents) {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = documents.where((document) {
      final matchesSearch = query.isEmpty ||
          document.name.toLowerCase().contains(query) ||
          document.reference.toLowerCase().contains(query) ||
          document.type.toLowerCase().contains(query);

      final matchesType =
          _typeFilter == 'Tous' || document.type == _typeFilter;

      final matchesCategory = _categoryFilter == 'Tous' ||
          _categoryOf(document) == _categoryFilter;

      return matchesSearch && matchesType && matchesCategory;
    }).toList();

    filtered.sort((a, b) {
      final comparison = a.addedDate.compareTo(b.addedDate);
      return _sortOrder == 'asc' ? comparison : -comparison;
    });

    return filtered;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _refreshDocuments() async {
    final future = _service.fetchDocuments();
    setState(() {
      documentsFuture = future;
    });
    await future;
  }

  String _errorText(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openDepositDialog() async {
    final uploaded = await showDialog<bool>(
      context: context,
      builder: (context) => _DepositDocumentDialog(service: _service),
    );
    if (uploaded == true && mounted) {
      _showMessage('Votre document a été déposé avec succès.');
      await _refreshDocuments();
    }
  }

  Future<void> _viewDocument(DocumentItem document) async {
    try {
      await _service.viewDocument(document);
    } catch (error) {
      _showMessage(_errorText(error));
    }
  }

  Future<void> _downloadDocument(DocumentItem document) async {
    try {
      await _service.downloadDocument(document);
      _showMessage('Le document a été téléchargé.');
    } catch (error) {
      _showMessage(_errorText(error));
    }
  }

  BoxDecoration cardDecoration({double radius = 18}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: dark.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget searchField() {
    return TextField(
      controller: _searchController,

      onChanged: (value) {
        _setSearchQuery(value);
      },

      style: const TextStyle(
        color: dark,
        fontSize: 14,
      ),

      decoration: InputDecoration(
        hintText: 'Rechercher un document...',

        hintStyle: const TextStyle(
          color: muted,
          fontSize: 13,
        ),

        prefixIcon: const Icon(
          Icons.search,
          color: primary,
        ),

        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  Icons.close,
                  color: muted,
                ),
                onPressed: () {
                  _searchController.clear();

                  _setSearchQuery('');
                },
              )
            : null,

        filled: true,
        fillColor: Colors.white,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget typeFilters() {
    const types = <String>['Tous', 'Contrat', 'Quittance', 'Attestation', 'Autre'];

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: types.map((type) {
        final selected = _typeFilter == type;

        return ChoiceChip(
          label: Text(type),
          selected: selected,
          showCheckmark: false,
          selectedColor: primary,
          backgroundColor: Colors.white,

          labelStyle: TextStyle(
            color: selected ? Colors.white : dark,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),

          side: BorderSide(
            color: selected ? primary : border,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),

          onSelected: (_) {
            _setTypeFilter(type);
          },
        );
      }).toList(),
    );
  }

  Widget sortFilters() {
    const options = <String, String>{
      'desc': 'Plus récents',
      'asc': 'Plus anciens',
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: options.entries.map((entry) {
        final selected = _sortOrder == entry.key;

        return ChoiceChip(
          label: Text(entry.value),
          selected: selected,
          showCheckmark: false,
          selectedColor: primary,
          backgroundColor: Colors.white,

          labelStyle: TextStyle(
            color: selected ? Colors.white : dark,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),

          side: BorderSide(
            color: selected ? primary : border,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),

          onSelected: (_) {
            _setSortOrder(entry.key);
          },
        );
      }).toList(),
    );
  }

  Widget categoryPanel(List<DocumentItem> documents) {
    final counts = <String, int>{
      'Tous': documents.length,
      'Contrats':
          documents.where((d) => _categoryOf(d) == 'Contrats').length,
      'Quittances':
          documents.where((d) => _categoryOf(d) == 'Quittances').length,
      'Autres': documents.where((d) => _categoryOf(d) == 'Autres').length,
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: counts.entries.map((entry) {
        final selected = _categoryFilter == entry.key;

        return InkWell(
          onTap: () => _setCategoryFilter(entry.key),
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? pastel : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: selected ? primary : border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? primary.withValues(alpha: 0.12)
                        : border,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${entry.value}',
                    style: TextStyle(
                      color: selected ? primary : muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget statisticCard(
    int value,
    String label,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.toString(),
                    style: const TextStyle(
                      color: dark,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget statistics(List<DocumentItem> documents) {
    final total = documents.length;
    final contracts =
        documents.where((d) => d.type == 'Contrat').length;
    final quittances =
        documents.where((d) => d.type == 'Quittance').length;
    final autres = documents
        .where(
          (d) => d.type != 'Contrat' && d.type != 'Quittance',
        )
        .length;

    final cards = <Widget>[
      statisticCard(total, 'Documents', Icons.folder_open_outlined, primary),
      statisticCard(contracts, 'Contrats', Icons.shield_outlined, red),
      statisticCard(
        quittances,
        'Quittances',
        Icons.receipt_long_outlined,
        const Color(0xFF14804A),
      ),
      statisticCard(
        autres,
        'Autres documents',
        Icons.description_outlined,
        const Color(0xFF9A6B20),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++)
                ...[
                  cards[i],
                  if (i != cards.length - 1) const SizedBox(height: 10),
                ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < cards.length; i++)
              ...[
                cards[i],
                if (i != cards.length - 1) const SizedBox(width: 12),
              ],
          ],
        );
      },
    );
  }

  Widget depositButton() {
    return ElevatedButton.icon(
      onPressed: _openDepositDialog,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Déposer un document'),
      style: ElevatedButton.styleFrom(
        backgroundColor: red,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget controls() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField(),
                    const SizedBox(height: 12),
                    depositButton(),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: searchField()),
                  const SizedBox(width: 12),
                  depositButton(),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          typeFilters(),
          const SizedBox(height: 10),
          sortFilters(),
        ],
      ),
    );
  }

  Widget banner() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDCEBFA), Color(0xFFF4F8FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: DocumentsWavePainter()),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mes documents',
                  style: TextStyle(
                    color: dark,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: red,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Retrouvez vos documents, contrats et quittances.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableCell(Widget child, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: child,
      ),
    );
  }

  Widget _headerCell(String label, {int flex = 1}) {
    return _tableCell(
      Text(
        label,
        style: const TextStyle(
          color: muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      flex: flex,
    );
  }

  Widget _tableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          _headerCell('Nom', flex: 4),
          const SizedBox(width: 10),
          _headerCell('Type'),
          const SizedBox(width: 10),
          _headerCell('Référence'),
          const SizedBox(width: 10),
          _headerCell("Date d'ajout"),
          const SizedBox(width: 10),
          _headerCell('Taille'),
          const SizedBox(width: 10),
          _headerCell('Actions'),
        ],
      ),
    );
  }

  Widget _typeBadge(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: pastel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        type,
        style: const TextStyle(
          color: primary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _documentActions(DocumentItem document) {
    final enabled = document.downloadAvailable;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Consulter',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.article_outlined, size: 18, color: primary),
          onPressed: enabled ? () => _viewDocument(document) : null,
        ),
        IconButton(
          tooltip: 'Télécharger',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.download_outlined, size: 18, color: primary),
          onPressed: enabled ? () => _downloadDocument(document) : null,
        ),
      ],
    );
  }

  Widget _documentRow(DocumentItem document) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          _tableCell(
            Text(
              document.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            flex: 4,
          ),
          const SizedBox(width: 10),
          _tableCell(_typeBadge(document.type)),
          const SizedBox(width: 10),
          _tableCell(
            Text(
              document.reference,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _tableCell(
            Text(
              _formatDate(document.addedDate),
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _tableCell(
            Text(
              document.size,
              style: const TextStyle(
                color: dark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _tableCell(
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _documentActions(document),
            ),
          ),
        ],
      ),
    );
  }

  Widget pagination(int currentPage, int totalPages) {
    if (totalPages <= 1) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_left, size: 18, color: primary),
            onPressed: currentPage > 1
                ? () => setState(() => _currentPage = currentPage - 1)
                : null,
          ),
          Text(
            'Page $currentPage sur $totalPages',
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_right, size: 18, color: primary),
            onPressed: currentPage < totalPages
                ? () => setState(() => _currentPage = currentPage + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget documentsTableCard(
    List<DocumentItem> documents,
    int totalPages,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Documents',
                    style: TextStyle(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${documents.length} document${documents.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: border),
          const SizedBox(height: 4),
          _tableHeader(),
          for (final document in documents) ...[
            _documentRow(document),
            const Divider(height: 1, color: border),
          ],
          pagination(_currentPage, totalPages),
        ],
      ),
    );
  }

  Widget emptyDocumentsState({required bool crmConnected, required bool noData}) {
    final String message;
    if (!crmConnected) {
      message = "Votre dossier n'est pas encore relié à votre espace client CRM.";
    } else if (noData) {
      message = "Aucun document n'est encore disponible dans votre espace client.";
    } else {
      message = 'Modifiez votre recherche ou vos filtres.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: pastel,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_open_outlined,
              color: primary,
              size: 42,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            noData ? 'Aucun document disponible' : 'Aucun résultat trouvé',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget content(DocumentsResult result) {
    final documents = result.documents;
    final filtered = _filterDocuments(documents);
    final totalPages = (filtered.length / pageSize).ceil();

    List<DocumentItem> paged = const <DocumentItem>[];

    if (filtered.isNotEmpty) {
      var start = (_currentPage - 1) * pageSize;

      if (start >= filtered.length) {
        start = 0;
      }

      paged = filtered.skip(start).take(pageSize).toList();
    }

    return RefreshIndicator(
      color: primary,
      onRefresh: () async {
        setState(() {
          documentsFuture = _service.fetchDocuments();
        });

        await documentsFuture;
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                banner(),

                const SizedBox(height: 20),

                statistics(documents),

                const SizedBox(height: 20),

                controls(),

                const SizedBox(height: 20),

                categoryPanel(documents),

                const SizedBox(height: 20),

                if (filtered.isEmpty)
                  emptyDocumentsState(
                    crmConnected: result.crmConnected,
                    noData: documents.isEmpty,
                  )
                else
                  documentsTableCard(paged, totalPages),

                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: FutureBuilder<DocumentsResult>(
          future: documentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: primary,
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return const Center(
                child: Text('Impossible de charger les documents.'),
              );
            }

            return content(snapshot.data!);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return _buildBody();
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        title: const Text('Carrez Connect'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }
}

class _DepositDocumentDialog extends StatefulWidget {
  const _DepositDocumentDialog({required this.service});

  final DocumentService service;

  @override
  State<_DepositDocumentDialog> createState() => _DepositDocumentDialogState();
}

class _DepositDocumentDialogState extends State<_DepositDocumentDialog> {
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);
  static const types = ['Contrat', 'Quittance', 'Attestation', 'Autre'];

  String _type = 'Contrat';
  PlatformFile? _file;
  String? _error;
  bool _submitting = false;

  Future<void> _pickFile() async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Choisir un document',
        type: FileType.custom,
        allowedExtensions: DocumentService.allowedExtensions,
      );
      if (picked != null && mounted) {
        setState(() {
          _file = picked;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Impossible de sélectionner le fichier.';
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final file = _file;
    if (file == null) {
      setState(() {
        _error = 'Sélectionnez un fichier à déposer.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.service.uploadDocument(type: _type, file: file);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: muted, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.upload_file_outlined, color: red),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Déposer un document',
              style: TextStyle(
                color: dark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: _fieldDecoration('Type de document'),
                dropdownColor: Colors.white,
                style: const TextStyle(
                  color: dark,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                items: [
                  for (final type in types)
                    DropdownMenuItem(value: type, child: Text(type)),
                ],
                onChanged: _submitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _type = value);
                        }
                      },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _pickFile,
                icon: const Icon(Icons.attach_file, size: 18),
                label: Text(
                  _file?.name ?? 'Choisir un fichier',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  minimumSize: const Size(0, 46),
                  alignment: Alignment.centerLeft,
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Formats acceptés : PDF, JPG ou PNG · 10 Mo maximum.',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: red,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Déposer'),
        ),
      ],
    );
  }
}

class DocumentsWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    void drawWave(double peakY, Color color) {
      final path = Path()
        ..moveTo(0, height)
        ..lineTo(0, peakY)
        ..quadraticBezierTo(
          width * 0.25,
          peakY - height * 0.3,
          width * 0.5,
          peakY,
        )
        ..quadraticBezierTo(
          width * 0.75,
          peakY + height * 0.3,
          width,
          peakY,
        )
        ..lineTo(width, height)
        ..close();

      canvas.drawPath(path, Paint()..color = color);
    }

    drawWave(height * 0.62, const Color(0xFFF4F8FC));
    drawWave(height * 0.42, const Color(0xFFE6F2FF));
  }

  @override
  bool shouldRepaint(covariant DocumentsWavePainter oldDelegate) {
    return false;
  }
}
