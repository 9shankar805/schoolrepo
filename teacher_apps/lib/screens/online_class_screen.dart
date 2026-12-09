import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/teacher_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class OnlineClassScreen extends StatefulWidget {
  const OnlineClassScreen({super.key});

  @override
  State<OnlineClassScreen> createState() => _OnlineClassScreenState();
}

class _OnlineClassScreenState extends State<OnlineClassScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  String _selectedFilter = 'all'; // all, live, scheduled, completed
  List<Map<String, dynamic>> _classes = [];
  Map<String, dynamic> _summary = {'total': 0, 'live': 0, 'scheduled': 0, 'completed': 0};

  @override
  void initState() {
    super.initState();
    _loadOnlineClasses();
  }

  Future<void> _loadOnlineClasses() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _api.getOnlineClasses();
      if (!mounted) return;
      if (res.success && res.data != null) {
        final rawList = res.data!['online_classes'];
        final rawSummary = res.data!['summary'];
        setState(() {
          _classes = rawList is List
              ? rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList()
              : [];
          if (rawSummary is Map) {
            _summary = Map<String, dynamic>.from(rawSummary);
          }
          _loading = false;
        });
      } else {
        setState(() {
          _error = res.message ?? 'Could not load online classes.';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Connection error: $e';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredClasses {
    if (_selectedFilter == 'all') return _classes;
    return _classes
        .where((c) => (c['status']?.toString().toLowerCase() ?? '') == _selectedFilter)
        .toList();
  }

  Future<void> _launchUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final uri = Uri.tryParse(trimmed.startsWith('http') ? trimmed : 'https://$trimmed');
    if (uri == null) {
      _showSnack('Invalid meeting link');
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      _showSnack('Could not open meeting link');
    }
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label copied to clipboard');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _changeStatus(int id, String newStatus, {String? recordingUrl}) async {
    final res = await _api.updateOnlineClassStatus(id, newStatus, recordingUrl: recordingUrl);
    if (!mounted) return;
    if (res.success) {
      _showSnack('Class marked as ${newStatus.toUpperCase()}');
      _loadOnlineClasses();
    } else {
      _showSnack(res.message ?? 'Failed to update status');
    }
  }

  Future<void> _deleteClass(int id, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Online Class?'),
        content: Text('Are you sure you want to remove "$title"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await _api.deleteOnlineClass(id);
    if (!mounted) return;
    if (res.success) {
      _showSnack('Online class deleted');
      _loadOnlineClasses();
    } else {
      _showSnack(res.message ?? 'Could not delete class');
    }
  }

  void _showRecordingDialog(Map<String, dynamic> oc) {
    final ctrl = TextEditingController(text: oc['recording_url']?.toString() ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Class Recording Link', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Recording URL (Google Drive / YouTube / Zoom)',
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final url = ctrl.text.trim();
              Navigator.pop(ctx);
              _changeStatus(oc['id'] as int, 'completed', recordingUrl: url);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openScheduleModal({Map<String, dynamic>? existing}) {
    final teacher = Provider.of<TeacherProvider>(context, listen: false);
    final availableClasses = teacher.teacherClasses.where((c) => c.classId != null).toList();
    TeacherClass? selectedClass;
    if (existing != null && availableClasses.isNotEmpty) {
      selectedClass = availableClasses.firstWhere(
        (c) => c.classId == existing['class_id'] && (existing['section_id'] == null || c.sectionId == existing['section_id']),
        orElse: () => availableClasses.first,
      );
    } else if (availableClasses.isNotEmpty) {
      selectedClass = availableClasses.first;
    }

    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final urlCtrl = TextEditingController(text: existing?['meeting_url']?.toString() ?? '');
    final idCtrl = TextEditingController(text: existing?['meeting_id']?.toString() ?? '');
    final passCtrl = TextEditingController(text: existing?['meeting_password']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    String platform = existing?['platform']?.toString() ?? 'google_meet';
    int duration = (existing?['duration_minutes'] is int) ? existing!['duration_minutes'] as int : 45;
    DateTime scheduledDate = existing?['scheduled_at'] != null
        ? (DateTime.tryParse(existing!['scheduled_at'].toString())?.toLocal() ?? DateTime.now().add(const Duration(hours: 1)))
        : DateTime.now().add(const Duration(hours: 1));
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.9),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      existing == null ? 'Schedule Online Class' : 'Edit Online Class',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    if (availableClasses.isNotEmpty) ...[
                      DropdownButtonFormField<TeacherClass>(
                        value: selectedClass,
                        decoration: InputDecoration(
                          labelText: 'Class & Section',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: availableClasses
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text('${c.section}${c.subject.isNotEmpty && c.subject != "Class Teacher" ? " (${c.subject})" : ""}'),
                                ))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedClass = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Topic / Class Title *',
                        hintText: 'e.g. Science — Force & Motion',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: platform,
                      decoration: InputDecoration(
                        labelText: 'Platform',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'google_meet', child: Text('Google Meet')),
                        DropdownMenuItem(value: 'zoom', child: Text('Zoom')),
                        DropdownMenuItem(value: 'teams', child: Text('Microsoft Teams')),
                        DropdownMenuItem(value: 'custom', child: Text('Custom Link')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => platform = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlCtrl,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: 'Meeting URL *',
                        hintText: 'https://meet.google.com/xxx-yyyy-zzz',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: scheduledDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 1)),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  scheduledDate = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    scheduledDate.hour,
                                    scheduledDate.minute,
                                  );
                                });
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Date',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: Text(DateFormat('MMM dd, yyyy').format(scheduledDate)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay.fromDateTime(scheduledDate),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  scheduledDate = DateTime(
                                    scheduledDate.year,
                                    scheduledDate.month,
                                    scheduledDate.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                });
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Time',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: Text(DateFormat('hh:mm a').format(scheduledDate)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: [30, 45, 60, 90, 120].contains(duration) ? duration : 45,
                      decoration: InputDecoration(
                        labelText: 'Duration',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('30 Minutes')),
                        DropdownMenuItem(value: 45, child: Text('45 Minutes')),
                        DropdownMenuItem(value: 60, child: Text('60 Minutes')),
                        DropdownMenuItem(value: 90, child: Text('90 Minutes')),
                        DropdownMenuItem(value: 120, child: Text('120 Minutes')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => duration = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: idCtrl,
                            decoration: InputDecoration(
                              labelText: 'Meeting ID (optional)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: passCtrl,
                            decoration: InputDecoration(
                              labelText: 'Passcode (optional)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Notes / Instructions (optional)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                if (titleCtrl.text.trim().isEmpty || urlCtrl.text.trim().isEmpty) {
                                  _showSnack('Please enter Title and Meeting URL');
                                  return;
                                }
                                if (selectedClass?.classId == null) {
                                  _showSnack('No assigned class found');
                                  return;
                                }
                                setModalState(() => saving = true);
                                final payload = {
                                  'title': titleCtrl.text.trim(),
                                  'description': descCtrl.text.trim(),
                                  'platform': platform,
                                  'meeting_url': urlCtrl.text.trim(),
                                  'meeting_id': idCtrl.text.trim(),
                                  'meeting_password': passCtrl.text.trim(),
                                  'scheduled_at': scheduledDate.toIso8601String(),
                                  'duration_minutes': duration,
                                  'class_id': selectedClass!.classId,
                                  if (selectedClass!.sectionId != null) 'section_id': selectedClass!.sectionId,
                                  if (selectedClass!.courseId != null) 'course_id': selectedClass!.courseId,
                                };
                                final res = existing == null
                                    ? await _api.createOnlineClass(payload)
                                    : await _api.updateOnlineClass(existing['id'] as int, payload);
                                setModalState(() => saving = false);
                                if (!ctx.mounted) return;
                                if (res.success) {
                                  Navigator.pop(ctx);
                                  _showSnack(existing == null ? 'Online class scheduled!' : 'Online class updated!');
                                  _loadOnlineClasses();
                                } else {
                                  _showSnack(res.message ?? 'Could not save online class');
                                }
                              },
                        child: Text(
                          saving ? 'Saving...' : (existing == null ? 'Schedule Online Class' : 'Save Changes'),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _filteredClasses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Classes'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadOnlineClasses,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openScheduleModal(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.video_call_rounded),
        label: const Text('New Class', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          // Summary Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: Row(
              children: [
                _statPill('Live Now', '${_summary['live'] ?? 0}', AppTheme.red, isDark),
                const SizedBox(width: 8),
                _statPill('Scheduled', '${_summary['scheduled'] ?? 0}', AppTheme.blue, isDark),
                const SizedBox(width: 8),
                _statPill('Completed', '${_summary['completed'] ?? 0}', AppTheme.green, isDark),
              ],
            ),
          ),

          // Filter Chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                for (final f in [
                  ('all', 'All'),
                  ('live', 'Live Now'),
                  ('scheduled', 'Scheduled'),
                  ('completed', 'Completed'),
                ])
                  GestureDetector(
                    onTap: () => setState(() => _selectedFilter = f.$1),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: _selectedFilter == f.$1
                            ? const LinearGradient(colors: [AppTheme.primary, AppTheme.secondary])
                            : null,
                        color: _selectedFilter == f.$1 ? null : (isDark ? AppTheme.darkCard : Colors.white),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        f.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _selectedFilter == f.$1 ? Colors.white : AppTheme.grey,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.grey),
                              const SizedBox(height: 12),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(onPressed: _loadOnlineClasses, child: const Text('Retry')),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadOnlineClasses,
                        child: items.isEmpty
                            ? ListView(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 28),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(20),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primary.withValues(alpha: 0.08),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.videocam_off_rounded, size: 48, color: AppTheme.primary),
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'No Online Classes Found',
                                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Tap "+ New Class" below to schedule a Google Meet, Zoom, or Teams session for your students.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(fontSize: 12.5, color: AppTheme.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(18, 4, 18, 88),
                                itemCount: items.length,
                                itemBuilder: (_, i) => _buildClassCard(items[i], isDark),
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String label, String value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildClassCard(Map<String, dynamic> oc, bool isDark) {
    final status = (oc['status']?.toString() ?? 'scheduled').toLowerCase();
    final platform = (oc['platform']?.toString() ?? 'google_meet').toLowerCase();
    final title = oc['title']?.toString() ?? 'Online Class';
    final classSection = oc['class_section']?.toString() ?? '';
    final courseName = oc['course_name']?.toString() ?? '';
    final scheduledLabel = oc['scheduled_label']?.toString() ?? oc['scheduled_at']?.toString() ?? '';
    final duration = oc['duration_minutes'] ?? 45;
    final meetingUrl = oc['meeting_url']?.toString() ?? '';
    final meetingId = oc['meeting_id']?.toString() ?? '';
    final meetingPass = oc['meeting_password']?.toString() ?? '';
    final recordingUrl = oc['recording_url']?.toString() ?? '';
    final id = oc['id'] as int;

    final Color statusColor = switch (status) {
      'live' => AppTheme.red,
      'scheduled' => AppTheme.blue,
      'completed' => AppTheme.green,
      _ => AppTheme.grey,
    };

    final String platformLabel = switch (platform) {
      'google_meet' => 'Google Meet',
      'zoom' => 'Zoom',
      'teams' => 'MS Teams',
      _ => 'Online Link',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: status == 'live' ? AppTheme.red.withValues(alpha: 0.45) : (isDark ? AppTheme.darkCardBorder : AppTheme.cardBorder),
          width: status == 'live' ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status == 'live' ? '● LIVE NOW' : status.toUpperCase(),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: statusColor),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  platformLabel,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.primary),
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'edit') _openScheduleModal(existing: oc);
                  if (val == 'copy') _copyText(meetingUrl, 'Meeting link');
                  if (val == 'recording') _showRecordingDialog(oc);
                  if (val == 'delete') _deleteClass(id, title);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Class')),
                  const PopupMenuItem(value: 'copy', child: Text('Copy Meeting Link')),
                  const PopupMenuItem(value: 'recording', child: Text('Add / Edit Recording')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppTheme.red))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            '$classSection${courseName.isNotEmpty ? " • $courseName" : ""}',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.grey),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: AppTheme.grey),
              const SizedBox(width: 5),
              Text('$scheduledLabel ($duration mins)', style: const TextStyle(fontSize: 12, color: AppTheme.grey)),
            ],
          ),
          if (meetingId.isNotEmpty || meetingPass.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  if (meetingId.isNotEmpty)
                    Expanded(
                      child: Text('ID: $meetingId', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                    ),
                  if (meetingPass.isNotEmpty)
                    Expanded(
                      child: Text('Pass: $meetingPass', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                    ),
                  InkWell(
                    onTap: () => _copyText(
                      'Link: $meetingUrl${meetingId.isNotEmpty ? "\nID: $meetingId" : ""}${meetingPass.isNotEmpty ? "\nPasscode: $meetingPass" : ""}',
                      'Class credentials',
                    ),
                    child: const Icon(Icons.copy_rounded, size: 16, color: AppTheme.primary),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (status != 'completed' && status != 'cancelled')
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: status == 'live' ? AppTheme.red : AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _launchUrl(meetingUrl),
                    icon: const Icon(Icons.videocam_rounded, size: 18),
                    label: Text(status == 'live' ? 'Join Live' : 'Join Link'),
                  ),
                ),
              if (status == 'scheduled') ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.green,
                    side: const BorderSide(color: AppTheme.green),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _changeStatus(id, 'live'),
                  child: const Text('Start Live'),
                ),
              ],
              if (status == 'live') ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.green,
                    side: const BorderSide(color: AppTheme.green),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _changeStatus(id, 'completed'),
                  child: const Text('End Class'),
                ),
              ],
              if (status == 'completed')
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => recordingUrl.isNotEmpty ? _launchUrl(recordingUrl) : _showRecordingDialog(oc),
                    icon: Icon(recordingUrl.isNotEmpty ? Icons.play_circle_fill_rounded : Icons.add_link_rounded, size: 18),
                    label: Text(recordingUrl.isNotEmpty ? 'Watch Recording' : 'Add Recording Link'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
