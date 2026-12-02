import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class StudyMaterialScreen extends StatefulWidget {
  const StudyMaterialScreen({super.key});

  @override
  State<StudyMaterialScreen> createState() => _StudyMaterialScreenState();
}

class _StudyMaterialScreenState extends State<StudyMaterialScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  List<Map<String, dynamic>> _notes = [];
  List<Map<String, dynamic>> _videos = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getStudyMaterials();
    if (!mounted) return;
    setState(() {
      _notes = res['notes'] ?? [];
      _videos = res['videos'] ?? [];
      _loading = false;
    });
  }

  Future<void> _openUrl(String? urlStr) async {
    if (urlStr != null && urlStr.isNotEmpty) {
      final uri = Uri.tryParse(urlStr);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resource link is not available.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Notes & Materials'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: isDark ? Colors.white54 : AppTheme.grey,
          indicatorColor: AppTheme.primary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          tabs: [
            Tab(text: 'PDF Notes (${_notes.length})'),
            Tab(text: 'Video Lessons (${_videos.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNotesList(),
                _buildVideosList(),
              ],
            ),
    );
  }

  Widget _buildNotesList() {
    if (_notes.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.menu_book_rounded,
        title: 'No study notes yet',
        subtitle: 'Chapter notes and worksheets uploaded by teachers will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        itemCount: _notes.length,
        itemBuilder: (context, idx) {
          final n = _notes[idx];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => _openUrl(n['downloadUrl']?.toString()),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Image.asset(
                      'assets/icons/3d/study_notes_icon.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.menu_book_rounded, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n['title']?.toString() ?? 'Study Note',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${n['subject'] ?? 'General'} • ${n['teacher'] ?? 'Teacher'}',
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
    );
  }

  Widget _buildVideosList() {
    if (_videos.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.play_circle_outline_rounded,
        title: 'No video lessons yet',
        subtitle: 'Recorded lectures and video links shared by teachers will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        itemCount: _videos.length,
        itemBuilder: (context, idx) {
          final v = _videos[idx];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => _openUrl(v['videoUrl']?.toString()),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppTheme.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.play_circle_filled_rounded, color: AppTheme.red, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v['title']?.toString() ?? 'Video Lesson',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${v['subject'] ?? 'General'} • ${v['duration'] ?? ''}',
                          style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, color: AppTheme.primary, size: 18),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
