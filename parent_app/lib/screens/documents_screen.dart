import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Requests', 'Official', 'Academic', 'Medical', 'Admission'];

  static const Map<String, String> _uploadTypes = {
    'birth_certificate': 'Birth Certificate',
    'national_id': 'National ID',
    'passport': 'Passport',
    'previous_marksheet': 'Previous Marksheet',
    'transfer_certificate': 'Previous School TC',
    'medical_certificate': 'Medical Certificate',
    'photo': 'Student Photo',
    'other': 'Other Document',
  };

  Future<void> _openDocument(BuildContext context, DocumentItem doc) async {
    if (doc.downloadUrl.isNotEmpty) {
      final uri = Uri.tryParse(doc.downloadUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (context.mounted) {
      final msg = doc.status == 'rejected'
          ? 'This request was rejected${doc.adminRemarks != null && doc.adminRemarks!.isNotEmpty ? ': ${doc.adminRemarks}' : '.'}'
          : 'Document "${doc.title}" is pending school processing and is not yet downloadable.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: doc.status == 'rejected' ? AppTheme.red : AppTheme.primary),
      );
    }
  }

  Future<void> _deleteDocument(BuildContext context, DocumentItem doc) async {
    if (doc.id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final api = context.read<ApiProvider>();
    final ok = await ApiService.deleteDocument(doc.id!);
    if (mounted) {
      if (ok) api.loadChildSpecificData();
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok ? 'Document deleted.' : 'Could not delete document.'),
          backgroundColor: ok ? AppTheme.green : AppTheme.red,
        ),
      );
    }
  }

  void _showUploadDocumentSheet(BuildContext context, Child child) {
    String docType = 'birth_certificate';
    final titleCtrl = TextEditingController(text: 'Birth Certificate');
    final notesCtrl = TextEditingController();
    String? pickedPath;
    String? pickedName;
    bool uploading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final fillColor = isDark ? AppTheme.darkSurface : AppTheme.lightBg;

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Upload Student Document',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  Text(
                    'Upload Birth Certificate or records for ${child.name}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.grey),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: docType,
                    decoration: InputDecoration(
                      labelText: 'Document Type',
                      filled: true,
                      fillColor: fillColor,
                    ),
                    items: _uploadTypes.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() {
                          docType = val;
                          if (titleCtrl.text.isEmpty || _uploadTypes.values.contains(titleCtrl.text)) {
                            titleCtrl.text = _uploadTypes[val] ?? '';
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Document Title',
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Notes (Optional)',
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: uploading
                        ? null
                        : () async {
                            final result = await FilePicker.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
                            );
                            if (result.isNotEmpty && result.first.path != null) {
                              setSheetState(() {
                                pickedPath = result.first.path!;
                                pickedName = result.first.name;
                              });
                            }
                          },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: fillColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: pickedPath != null ? AppTheme.primary : AppTheme.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            pickedPath != null ? Icons.check_circle_rounded : Icons.attach_file_rounded,
                            color: pickedPath != null ? AppTheme.green : AppTheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              pickedName ?? 'Choose PDF or Image (max 10 MB)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: pickedPath != null ? AppTheme.textPrimary : AppTheme.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: uploading ||
                              pickedPath == null ||
                              titleCtrl.text.trim().isEmpty ||
                              child.id == null ||
                              child.id == 0
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final api = context.read<ApiProvider>();
                              setSheetState(() => uploading = true);
                              final res = await ApiService.uploadDocument(
                                childId: child.id!,
                                documentType: docType,
                                title: titleCtrl.text.trim(),
                                filePath: pickedPath!,
                                notes: notesCtrl.text.trim(),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                api.loadChildSpecificData();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(res['message'] ?? 'Uploaded'),
                                    backgroundColor: res['success'] == true ? AppTheme.green : AppTheme.red,
                                  ),
                                );
                              }
                            },
                      child: uploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Upload to School Vault'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRequestCertificateSheet(BuildContext context, Child child) {
    String certType = 'Transfer Certificate (TC)';
    final reasonCtrl = TextEditingController();
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final fillColor = isDark ? AppTheme.darkSurface : AppTheme.lightBg;

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Apply for Certificate / TC',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                Text(
                  'Application for ${child.name} (handled by School Admin)',
                  style: const TextStyle(fontSize: 12, color: AppTheme.grey),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: certType,
                  decoration: InputDecoration(
                    labelText: 'Certificate Type',
                    filled: true,
                    fillColor: fillColor,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Transfer Certificate (TC)', child: Text('Transfer Certificate (TC)')),
                    DropdownMenuItem(value: 'Character Certificate', child: Text('Character Certificate')),
                    DropdownMenuItem(value: 'Bonafide Student Certificate', child: Text('Bonafide Student Certificate')),
                    DropdownMenuItem(value: 'School Leaving Certificate (SLC)', child: Text('School Leaving Certificate (SLC)')),
                    DropdownMenuItem(value: 'Fee Clearance Certificate', child: Text('Fee Clearance Certificate')),
                    DropdownMenuItem(value: 'Recommendation Letter', child: Text('Recommendation Letter')),
                  ],
                  onChanged: (val) {
                    if (val != null) setSheetState(() => certType = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Purpose / Reason',
                    hintText: 'e.g., Moving to another city / Passport / Scholarship',
                    filled: true,
                    fillColor: fillColor,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: submitting || child.id == null || child.id == 0
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final api = context.read<ApiProvider>();
                            setSheetState(() => submitting = true);
                            final res = await ApiService.requestCertificate(
                              childId: child.id!,
                              certificateType: certType,
                              reason: reasonCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              api.loadChildSpecificData();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(res['message'] ?? 'Done'),
                                  backgroundColor: res['success'] == true ? AppTheme.green : AppTheme.red,
                                ),
                              );
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Submit Application to School'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'issued':
      case 'verified':
        return const Color(0xFFDCFCE7);
      case 'accepted':
        return const Color(0xFFDBEAFE);
      case 'rejected':
        return const Color(0xFFFEE2E2);
      case 'pending':
      default:
        return const Color(0xFFFEF3C7);
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case 'issued':
      case 'verified':
        return const Color(0xFF15803D);
      case 'accepted':
        return const Color(0xFF1D4ED8);
      case 'rejected':
        return const Color(0xFFB91C1C);
      case 'pending':
      default:
        return const Color(0xFFB45309);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final child = api.selectedChild;
    final docs = api.documents.where((d) {
      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Requests') return d.recordKind == 'certificate_request' || d.recordKind == 'transfer';
      return d.type.toLowerCase().contains(_selectedFilter.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents & Certificates'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showUploadDocumentSheet(context, child),
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('Upload Document', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRequestCertificateSheet(context, child),
                    icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                    label: const Text('Apply Cert. / TC', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: AppTheme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: _filters.map((f) {
                final isSel = f == _selectedFilter;
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilter = f),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel ? AppTheme.primary : (isDark ? AppTheme.darkCard : Colors.white),
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                      border: Border.all(
                        color: isSel ? AppTheme.primary : (isDark ? AppTheme.darkBorder : AppTheme.border),
                      ),
                    ),
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSel ? Colors.white : (isDark ? Colors.white70 : AppTheme.textPrimary),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: docs.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.folder_open_rounded,
                    title: 'No documents or requests yet',
                    subtitle: 'Upload your child\'s Birth Certificate or apply for a Transfer / Character Certificate above.',
                  )
                : RefreshIndicator(
                    onRefresh: () => api.loadChildSpecificData(),
                    color: AppTheme.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
                      itemCount: docs.length,
                      itemBuilder: (context, idx) {
                        final doc = docs[idx];
                        final badgeText = doc.statusLabel.isNotEmpty
                            ? doc.statusLabel
                            : (doc.status.isNotEmpty ? doc.status : doc.fileSize);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            onTap: () => _openDocument(context, doc),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryLight,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Image.asset(
                                        'assets/icons/3d/documents_icon.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(
                                          Icons.insert_drive_file_outlined,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            doc.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${doc.type} • ${doc.date}',
                                            style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (badgeText.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusBg(doc.status),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: _statusFg(doc.status),
                                          ),
                                        ),
                                      ),
                                    if (doc.downloadUrl.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.download_rounded, color: AppTheme.primary, size: 20),
                                    ],
                                    if (doc.canDelete) ...[
                                      const SizedBox(width: 4),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.red, size: 20),
                                        onPressed: () => _deleteDocument(context, doc),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ],
                                ),
                                if (doc.adminRemarks != null && doc.adminRemarks!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: isDark ? AppTheme.darkSurface : AppTheme.lightBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'School Note: ${doc.adminRemarks}',
                                      style: const TextStyle(fontSize: 11.5, color: AppTheme.grey),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
