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
  final List<String> _filters = ['All', 'Official', 'Academic', 'Medical', 'Admission'];

  Future<void> _openDocument(BuildContext context, DocumentItem doc) async {
    if (doc.downloadUrl.isNotEmpty) {
      final uri = Uri.tryParse(doc.downloadUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Document "${doc.title}" is not yet available for download.'),
          backgroundColor: AppTheme.primary,
        ),
      );
    }
  }

  void _showRequestCertificateSheet(BuildContext context, Child child) {
    String certType = 'Character Certificate';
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
                      'Request Official Certificate',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                Text(
                  'Request for ${child.name}',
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
                    DropdownMenuItem(value: 'Character Certificate', child: Text('Character Certificate')),
                    DropdownMenuItem(value: 'Transfer Certificate (TC)', child: Text('Transfer Certificate (TC)')),
                    DropdownMenuItem(value: 'Bonafide Student Certificate', child: Text('Bonafide Student Certificate')),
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
                    labelText: 'Purpose / Reason (Optional)',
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
                        : const Text('Submit Certificate Request'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final child = api.selectedChild;
    final docs = api.documents.where((d) {
      if (_selectedFilter == 'All') return true;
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showRequestCertificateSheet(context, child),
        icon: const Icon(Icons.description_outlined),
        label: const Text('Request Certificate', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                    title: 'No documents found',
                    subtitle: 'Student certificates and school documents will appear here.',
                  )
                : RefreshIndicator(
                    onRefresh: () => api.loadChildSpecificData(),
                    color: AppTheme.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                      itemCount: docs.length,
                      itemBuilder: (context, idx) {
                        final doc = docs[idx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            onTap: () => _openDocument(context, doc),
                            padding: const EdgeInsets.all(14),
                            child: Row(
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
                                        '${doc.type} • ${doc.fileSize} • ${doc.date}',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.download_rounded, color: AppTheme.primary, size: 20),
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
