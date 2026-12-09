import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../widgets/common_widgets.dart';
import '../providers/teacher_provider.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});
  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  final ApiService _apiService = ApiService();
  int _selectedClass = 0;
  String _filter = 'All';
  final _filters = ['All', 'PDF', 'Video', 'Doc', 'Link'];

  List<Map<String, dynamic>> _resources = [];

  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  Future<void> _loadResources() async {
    final res = await _apiService.getResources();
    if (!mounted) return;
    if (res.success && res.data != null) {
      final raw = res.data!['resources'] ?? res.data!['data'] ?? [];
      if (raw is List) {
        setState(() {
          _resources = raw.whereType<Map>().map((e) {
            final m = Map<String, dynamic>.from(e);
            return <String, dynamic>{
              'id': m['id'],
              'title': m['title']?.toString() ?? 'Resource',
              'description': m['description']?.toString() ?? '',
              'type': (m['type']?.toString() ?? 'PDF').toUpperCase(),
              'size': '',
              'class': m['class']?.toString() ?? 'All Classes',
              'date': m['date']?.toString() ?? '',
              'downloads': 0,
              'file_url': m['file_url'],
              'external_url': m['external_url'],
            };
          }).toList();
        });
      }
    }
  }

  List<Map<String, dynamic>> _getFiltered(List<TeacherClass> classes) {
    var list = _resources;
    if (_selectedClass > 0 && _selectedClass <= classes.length) {
      final targetSec = classes[_selectedClass - 1].section;
      list = list.where((r) => r['class'] == targetSec).toList();
    }
    if (_filter != 'All') {
      list = list.where((r) => r['type'] == _filter).toList();
    }
    return list;
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'PDF': return Icons.picture_as_pdf_outlined;
      case 'Video': return Icons.play_circle_outline_rounded;
      case 'Link': return Icons.link_rounded;
      default: return Icons.description_outlined;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'PDF': return Colors.red;
      case 'Video': return AppTheme.blue;
      case 'Link': return AppTheme.teal;
      default: return AppTheme.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacherProvider = Provider.of<TeacherProvider>(context);
    final classesList = teacherProvider.teacherClasses;
    final filtered = _getFiltered(classesList);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resources'),
        leading: CircleIconButton(icon: Icons.arrow_back_ios_new,
            onTap: () => Navigator.pop(context), size: 38),
        leadingWidth: 60,
        actions: [
          CircleIconButton(icon: Icons.upload_outlined, onTap: () => _showUploadSheet(),
              bgColor: AppTheme.primary, iconColor: Colors.white, size: 38),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(children: [
        // Class selector
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: classesList.length + 1,
            itemBuilder: (_, i) {
              final sel = i == _selectedClass;
              final label = i == 0 ? 'All Classes' : classesList[i - 1].section;
              return GestureDetector(
                onTap: () => setState(() => _selectedClass = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: sel ? const LinearGradient(
                        colors: [AppTheme.primary, AppTheme.secondary]) : null,
                    color: sel ? null : (Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkCard : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(label, style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : AppTheme.grey)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Type filter
        SizedBox(
          height: 36,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _filters.length,
            itemBuilder: (_, i) {
              final sel = _filters[i] == _filter;
              return GestureDetector(
                onTap: () => setState(() => _filter = _filters[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                        blurRadius: 4, offset: const Offset(0, 1))],
                  ),
                  child: Text(_filters[i], style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : AppTheme.grey)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Column(
                  mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.folder_open_outlined, size: 64, color: AppTheme.grey),
                  SizedBox(height: 12),
                  Text('No resources found', style: TextStyle(color: AppTheme.grey)),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    final typeColor = _colorForType(r['type'] as String);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
                            blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Row(children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14)),
                          child: Icon(_iconForType(r['type'] as String),
                              color: typeColor, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r['title'] as String,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Row(children: [
                            PillBadge(label: r['type'] as String,
                                color: typeColor.withOpacity(0.1), textColor: typeColor),
                            const SizedBox(width: 6),
                            if ((r['size'] as String).isNotEmpty)
                              Text(r['size'] as String,
                                  style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                          ]),
                          const SizedBox(height: 3),
                          Text('${r['class']} • ${r['date']}',
                              style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          IconButton(
                            icon: const Icon(Icons.download_outlined,
                                color: AppTheme.primary, size: 20),
                            onPressed: () {},
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(height: 4),
                          Text('${r['downloads']}',
                              style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                        ]),
                      ]),
                    ).animate().fadeIn(delay: (i * 50).ms);
                  },
                ),
        ),
      ]),
    );
  }

  void _showUploadSheet() {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedType = 'PDF';
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(modalCtx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Add Study Resource', style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.dark)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: ['PDF', 'Video', 'Doc', 'Link'].map((t) => ChoiceChip(
                  label: Text(t),
                  selected: selectedType == t,
                  onSelected: (_) => setModalState(() => selectedType = t),
                )).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Resource Title *',
                  filled: true,
                  fillColor: AppTheme.lightBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: InputDecoration(
                  labelText: 'Resource Link / URL',
                  filled: true,
                  fillColor: AppTheme.lightBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Description',
                  filled: true,
                  fillColor: AppTheme.lightBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: saving ? null : () async {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    setModalState(() => saving = true);
                    final res = await _apiService.createResource({
                      'title': title,
                      'type': selectedType,
                      'external_url': urlCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                    });
                    if (!modalCtx.mounted) return;
                    Navigator.pop(modalCtx);
                    if (res.success) {
                      _loadResources();
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: Text(saving ? 'Saving...' : 'Save Resource', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _UploadOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _UploadOption({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 10,
              fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}
