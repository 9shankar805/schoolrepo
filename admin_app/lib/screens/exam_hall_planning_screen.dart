import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ExamHallPlanningScreen extends StatefulWidget {
  const ExamHallPlanningScreen({super.key});

  @override
  State<ExamHallPlanningScreen> createState() => _ExamHallPlanningScreenState();
}

class _ExamHallPlanningScreenState extends State<ExamHallPlanningScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabController;

  bool _isLoading = true;
  String? _error;
  List<dynamic> _halls = [];
  List<dynamic> _schedules = [];
  List<dynamic> _exams = [];
  List<dynamic> _classes = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchOverview();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchOverview() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final res = await _api.getExamHallsOverview();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (res.success && res.data != null) {
        _halls = (res.data!['halls'] as List<dynamic>?) ?? [];
        _schedules = (res.data!['schedules'] as List<dynamic>?) ?? [];
        _exams = (res.data!['exams'] as List<dynamic>?) ?? [];
        _classes = (res.data!['classes'] as List<dynamic>?) ?? [];
      } else {
        _error = res.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Hall & Seat Planning',
          style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchOverview,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.royalBlue,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.royalBlue,
          tabs: const [
            Tab(icon: Icon(Icons.meeting_room_rounded, size: 18), text: 'Hall Planning'),
            Tab(icon: Icon(Icons.event_seat_rounded, size: 18), text: 'Seat Planning'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppTheme.royalBlue,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Add Exam Hall', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _showHallFormSheet(),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.textMuted),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textMuted)),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _fetchOverview,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildHallPlanningTab(),
                    _buildSeatPlanningTab(),
                  ],
                ),
    );
  }

  Widget _buildHallPlanningTab() {
    final totalCapacity = _halls.fold<int>(0, (sum, h) => sum + ((h['capacity'] as num?)?.toInt() ?? 0));
    final activeHalls = _halls.where((h) => h['is_active'] != false).length;

    return RefreshIndicator(
      onRefresh: _fetchOverview,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Row(
            children: [
              Expanded(child: _kpiTile('Total Halls', '${_halls.length}', AppTheme.royalBlue)),
              const SizedBox(width: 10),
              Expanded(child: _kpiTile('Active Rooms', '$activeHalls', AppTheme.emerald)),
              const SizedBox(width: 10),
              Expanded(child: _kpiTile('Total Seats', '$totalCapacity', AppTheme.purple)),
            ],
          ),
          const SizedBox(height: 16),
          if (_halls.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkBorder : AppTheme.borderLight,
                ),
              ),
              child: const Column(
                children: [
                  Icon(Icons.meeting_room_outlined, size: 48, color: AppTheme.textMuted),
                  SizedBox(height: 10),
                  Text('No exam halls configured yet.', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Tap + Add Exam Hall to define rooms, benches, and seat capacity.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ],
              ),
            )
          else
            ..._halls.map((raw) {
              final h = Map<String, dynamic>.from(raw as Map);
              final hallId = (h['id'] as num?)?.toInt() ?? 0;
              final cols = (h['columns'] as num?)?.toInt() ?? 4;
              final benches = (h['benches_per_column'] as num?)?.toInt() ?? 5;
              final spb = (h['students_per_bench'] as num?)?.toInt() ?? 2;
              final capacity = (h['capacity'] as num?)?.toInt() ?? 0;
              final isActive = h['is_active'] != false;
              final locationParts = [
                if ((h['building'] ?? '').toString().isNotEmpty) h['building'].toString(),
                if ((h['floor'] ?? '').toString().isNotEmpty) 'Floor ${h['floor']}',
              ];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.meeting_room_rounded, color: AppTheme.royalBlue, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        h['hall_name']?.toString() ?? 'Hall',
                                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 15),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isActive ? AppTheme.emeraldLight : AppTheme.roseLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        isActive ? 'ACTIVE' : 'INACTIVE',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: isActive ? AppTheme.emerald : AppTheme.crimson,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (locationParts.isNotEmpty)
                                  Text(locationParts.join(' • '), style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('$capacity', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.royalBlue)),
                              const Text('seats', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _chipInfo('$cols Columns'),
                          _chipInfo('$benches Benches/Col'),
                          _chipInfo('$spb Student${spb > 1 ? 's' : ''}/Bench'),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.royalBlue,
                                side: const BorderSide(color: AppTheme.royalBlue),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.grid_view_rounded, size: 16),
                              label: Text('Benches (${(h['total_benches'] as num?)?.toInt() ?? (cols * benches)})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              onPressed: () => _openBenchManagement(h),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.royalBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.event_seat_rounded, size: 16),
                              label: const Text('Plan Seats', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              onPressed: () => _openQuickSeatPlan(hallId),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: AppTheme.royalBlue, size: 20),
                            tooltip: 'Edit Hall',
                            onPressed: () => _showHallFormSheet(existing: h),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.crimson, size: 20),
                            tooltip: 'Delete Hall',
                            onPressed: () => _confirmDeleteHall(hallId, h['hall_name']?.toString() ?? 'Hall'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSeatPlanningTab() {
    return RefreshIndicator(
      onRefresh: _fetchOverview,
      child: _schedules.isEmpty
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkBorder : AppTheme.borderLight,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.event_seat_outlined, size: 48, color: AppTheme.textMuted),
                      const SizedBox(height: 12),
                      const Text('No seat plans created yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 6),
                      const Text(
                        'Go to Hall Planning and tap "Plan Seats" on any hall to start allocating students.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: () => _tabController.animateTo(0),
                        child: const Text('Go to Hall Planning'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: _schedules.length,
              itemBuilder: (ctx, idx) {
                final s = Map<String, dynamic>.from(_schedules[idx] as Map);
                final schedId = (s['id'] as num?)?.toInt() ?? 0;
                final allocated = (s['allocated_count'] as num?)?.toInt() ?? 0;
                final capacity = (s['hall_capacity'] as num?)?.toInt() ?? 0;
                final progress = capacity > 0 ? (allocated / capacity).clamp(0.0, 1.0) : 0.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openSeatPlanStudio(schedId),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  s['exam_name']?.toString() ?? 'Exam Schedule',
                                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 15),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  s['hall_name']?.toString() ?? 'Hall',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.royalBlue),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${s['class_name'] ?? 'Multi-Class'} • ${s['exam_date'] ?? ''} (${s['start_time'] ?? ''})',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Seated: $allocated / $capacity students',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              const Text(
                                'Open Seat Grid →',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.royalBlue),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                allocated > 0 ? AppTheme.emerald : AppTheme.royalBlue,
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

  Future<void> _openQuickSeatPlan(int hallId) async {
    int? selectedExamId;
    if (_exams.isNotEmpty) {
      selectedExamId = await showDialog<int?>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Select Exam (Optional)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Choose an exam for this hall or use a General Hall Seating Plan:', style: TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('General Hall Seating Plan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                leading: const Icon(Icons.event_seat_rounded, color: AppTheme.royalBlue),
                onTap: () => Navigator.pop(ctx, 0),
              ),
              ..._exams.take(6).map((e) => ListTile(
                    title: Text(e['exam_name']?.toString() ?? 'Exam', style: const TextStyle(fontSize: 13)),
                    subtitle: Text(e['class_name']?.toString() ?? '', style: const TextStyle(fontSize: 11)),
                    leading: const Icon(Icons.assignment_rounded, color: AppTheme.purple),
                    onTap: () => Navigator.pop(ctx, (e['id'] as num?)?.toInt() ?? 0),
                  )),
            ],
          ),
        ),
      );
      if (selectedExamId == null) return;
    }

    final res = await _api.quickPlanExamHall(
      hallId: hallId,
      examId: (selectedExamId != null && selectedExamId > 0) ? selectedExamId : null,
    );
    if (!mounted) return;
    if (res.success && res.data != null) {
      await _openSeatPlanStudio(res.data!);
      _fetchOverview();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message), backgroundColor: AppTheme.crimson),
      );
    }
  }

  Future<void> _openSeatPlanStudio(int scheduleId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SeatPlanStudioPage(
          scheduleId: scheduleId,
          classes: _classes,
        ),
      ),
    );
    _fetchOverview();
  }

  void _showHallFormSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['hall_name']?.toString() ?? '');
    final buildingCtrl = TextEditingController(text: existing?['building']?.toString() ?? '');
    final floorCtrl = TextEditingController(text: existing?['floor']?.toString() ?? '');
    final colsCtrl = TextEditingController(text: (existing?['columns'] ?? 4).toString());
    final benchesCtrl = TextEditingController(text: (existing?['benches_per_column'] ?? 5).toString());
    final notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    int studentsPerBench = ((existing?['students_per_bench'] as num?)?.toInt() ?? 2).clamp(1, 3);
    bool isActive = existing?['is_active'] != false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final cols = int.tryParse(colsCtrl.text.trim()) ?? 0;
          final benches = int.tryParse(benchesCtrl.text.trim()) ?? 0;
          final totalBenches = cols * benches;
          final totalSeats = totalBenches * studentsPerBench;

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: AppTheme.iosHandle()),
                  const SizedBox(height: 14),
                  Text(isEdit ? 'Edit Exam Hall' : 'Add Exam Hall', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Hall / Room Name *', hintText: 'e.g. Hall A / Room 101', isDense: true),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: buildingCtrl,
                          decoration: const InputDecoration(labelText: 'Building / Block', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: floorCtrl,
                          decoration: const InputDecoration(labelText: 'Floor', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: colsCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: const InputDecoration(labelText: 'Columns *', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: benchesCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: const InputDecoration(labelText: 'Benches/Col *', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: studentsPerBench,
                          decoration: const InputDecoration(labelText: 'Per Bench', isDense: true),
                          items: const [
                            DropdownMenuItem(value: 1, child: Text('1')),
                            DropdownMenuItem(value: 2, child: Text('2')),
                            DropdownMenuItem(value: 3, child: Text('3')),
                          ],
                          onChanged: (v) => setS(() => studentsPerBench = v ?? 2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'Layout Preview: $totalBenches benches • $totalSeats total seats',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.royalBlue),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes (optional)', isDense: true),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active Hall', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    value: isActive,
                    onChanged: (v) => setS(() => isActive = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty || cols < 1 || benches < 1) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter hall name, columns, and benches.')),
                          );
                          return;
                        }
                        Navigator.pop(ctx);
                        final payload = {
                          'hall_name': nameCtrl.text.trim(),
                          'building': buildingCtrl.text.trim(),
                          'floor': floorCtrl.text.trim(),
                          'columns': cols,
                          'benches_per_column': benches,
                          'students_per_bench': studentsPerBench,
                          'notes': notesCtrl.text.trim(),
                          'is_active': isActive,
                        };
                        final res = isEdit
                            ? await _api.updateExamHall((existing['id'] as num).toInt(), payload)
                            : await _api.createExamHall(payload);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(res.message),
                              backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                            ),
                          );
                          if (res.success) _fetchOverview();
                        }
                      },
                      child: Text(isEdit ? 'Save Hall Changes' : 'Create Exam Hall'),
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

  void _confirmDeleteHall(int id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Exam Hall'),
        content: Text('Delete "$name"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.crimson),
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await _api.deleteExamHall(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res.message), backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson),
                );
                if (res.success) _fetchOverview();
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _kpiTile(String label, String value, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
          const SizedBox(height: 4),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  Widget _chipInfo(String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : AppTheme.textMain,
        ),
      ),
    );
  }

  void _openBenchManagement(Map<String, dynamic> hall) {
    final hallId = (hall['id'] as num?)?.toInt() ?? 0;
    final hallName = hall['hall_name']?.toString() ?? 'Exam Hall';
    final defaultCols = ((hall['columns'] as num?)?.toInt() ?? 4).clamp(1, 20);
    final defaultBenches = ((hall['benches_per_column'] as num?)?.toInt() ?? 5).clamp(1, 50);
    final defaultSpb = ((hall['students_per_bench'] as num?)?.toInt() ?? 2).clamp(1, 4);

    // Load custom per-column bench layout if saved, else generate uniform grid
    List<List<int>> buildInitialLayout() {
      final rawLayout = hall['seating_layout'];
      if (rawLayout is Map && rawLayout['columns'] is List) {
        final rawCols = rawLayout['columns'] as List;
        if (rawCols.isNotEmpty) {
          return rawCols.map<List<int>>((col) {
            if (col is List) {
              return col.map<int>((s) => ((s as num?)?.toInt() ?? defaultSpb).clamp(0, 4)).toList();
            }
            return <int>[];
          }).toList();
        }
      }
      return List.generate(defaultCols, (_) => List.filled(defaultBenches, defaultSpb, growable: true));
    }

    List<List<int>> colLayout = buildInitialLayout();
    bool hasChanges = false;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final totalBenches = colLayout.fold<int>(0, (sum, c) => sum + c.where((s) => s > 0).length);
          final totalSeats = colLayout.fold<int>(0, (sum, c) => sum + c.fold<int>(0, (s, b) => s + b));

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.88,
            minChildSize: 0.55,
            maxChildSize: 0.96,
            builder: (_, scrollCtrl) => SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.royalBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.grid_view_rounded, color: AppTheme.royalBlue, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$hallName — Bench Manager',
                                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${colLayout.length} Columns • $totalBenches Benches • $totalSeats Seats',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: colLayout.length < 20
                              ? () => setS(() {
                                    colLayout.add([defaultSpb]);
                                    hasChanges = true;
                                  })
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Column', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  if (hasChanges)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: saving
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.save_rounded, size: 17),
                          label: Text(
                            saving ? 'Saving Layout...' : 'Save Bench Layout ($totalBenches Benches • $totalSeats Seats)',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: saving
                              ? null
                              : () async {
                                  setS(() => saving = true);
                                  final res = await _api.updateExamHall(hallId, {
                                    'seating_layout': {'columns': colLayout},
                                  });
                                  if (!ctx.mounted) return;
                                  setS(() => saving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message),
                                      backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                    ),
                                  );
                                  if (res.success) {
                                    Navigator.pop(ctx);
                                    _fetchOverview();
                                  }
                                },
                        ),
                      ),
                    ),
                  // Per-Column Bench Layout with Add / Delete per Bench & Column
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: List.generate(colLayout.length, (cIdx) {
                            final colNum = cIdx + 1;
                            final benches = colLayout[cIdx];
                            return Container(
                              width: 164,
                              margin: EdgeInsets.only(right: cIdx < colLayout.length - 1 ? 10 : 0),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.darkCard : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderLight),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppTheme.royalBlue.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Col $colNum (${benches.where((s) => s > 0).length})',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.royalBlue,
                                          ),
                                        ),
                                        if (colLayout.length > 1)
                                          InkWell(
                                            onTap: () => setS(() {
                                              colLayout.removeAt(cIdx);
                                              hasChanges = true;
                                            }),
                                            child: const Icon(Icons.delete_outline_rounded, size: 15, color: AppTheme.crimson),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (benches.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 14),
                                      child: Text('No benches', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                    ),
                                  ...List.generate(benches.length, (bIdx) {
                                    final rowNum = bIdx + 1;
                                    final benchSeats = benches[bIdx];
                                    if (benchSeats == 0) {
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF1F5F9).withValues(alpha: 0.6),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'R$rowNum • Empty',
                                              style: const TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                                            ),
                                            InkWell(
                                              onTap: () => setS(() {
                                                benches[bIdx] = defaultSpb;
                                                hasChanges = true;
                                              }),
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.royalBlue.withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  '+ Add',
                                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: isDark ? AppTheme.darkSurface : const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'C$colNum-R$rowNum',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark ? Colors.white : AppTheme.dark,
                                                ),
                                              ),
                                              const Spacer(),
                                              // Decrease seats on this bench
                                              InkWell(
                                                onTap: benchSeats > 1
                                                    ? () => setS(() {
                                                          benches[bIdx] = benchSeats - 1;
                                                          hasChanges = true;
                                                        })
                                                    : null,
                                                child: Icon(
                                                  Icons.remove_circle_outline_rounded,
                                                  size: 15,
                                                  color: benchSeats > 1 ? AppTheme.royalBlue : AppTheme.grey,
                                                ),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                                child: Text(
                                                  '$benchSeats',
                                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                                ),
                                              ),
                                              // Increase seats on this bench (up to 4)
                                              InkWell(
                                                onTap: benchSeats < 4
                                                    ? () => setS(() {
                                                          benches[bIdx] = benchSeats + 1;
                                                          hasChanges = true;
                                                        })
                                                    : null,
                                                child: Icon(
                                                  Icons.add_circle_outline_rounded,
                                                  size: 15,
                                                  color: benchSeats < 4 ? AppTheme.royalBlue : AppTheme.grey,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              // Mark this row slot as No Bench (keeps row aligned!)
                                              InkWell(
                                                onTap: () => setS(() {
                                                  benches[bIdx] = 0;
                                                  hasChanges = true;
                                                }),
                                                child: const Icon(Icons.close_rounded, size: 15, color: AppTheme.crimson),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: List.generate(benchSeats, (sIdx) {
                                              return Expanded(
                                                child: Container(
                                                  margin: EdgeInsets.only(right: sIdx < benchSeats - 1 ? 3 : 0),
                                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.royalBlue.withValues(alpha: 0.14),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    'S${sIdx + 1}',
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppTheme.royalBlue,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.royalBlue,
                                        side: BorderSide(color: AppTheme.royalBlue.withValues(alpha: 0.45)),
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                                      ),
                                      icon: const Icon(Icons.add_rounded, size: 15),
                                      label: const Text('Add Bench', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      onPressed: benches.length < 50
                                          ? () => setS(() {
                                                benches.add(defaultSpb);
                                                hasChanges = true;
                                              })
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.event_seat_rounded, size: 18),
                        label: const Text('Plan Student Seats in This Room', style: TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openQuickSeatPlan(hallId);
                        },
                      ),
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
}

class _SeatPlanStudioPage extends StatefulWidget {
  final int scheduleId;
  final List<dynamic> classes;

  const _SeatPlanStudioPage({
    required this.scheduleId,
    required this.classes,
  });

  @override
  State<_SeatPlanStudioPage> createState() => _SeatPlanStudioPageState();
}

class _SeatPlanStudioPageState extends State<_SeatPlanStudioPage> {
  final ApiService _api = ApiService();
  bool _loading = true;
  Map<String, dynamic>? _schedule;
  Map<String, dynamic>? _hall;
  List<dynamic> _allocations = [];

  @override
  void initState() {
    super.initState();
    _loadSeats();
  }

  Future<void> _loadSeats() async {
    setState(() => _loading = true);
    final res = await _api.getExamHallSeats(widget.scheduleId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.success && res.data != null) {
        _schedule = res.data!['schedule'] as Map<String, dynamic>?;
        _hall = res.data!['hall'] as Map<String, dynamic>?;
        _allocations = (res.data!['allocations'] as List<dynamic>?) ?? [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hallName = _hall?['hall_name']?.toString() ?? 'Exam Hall';
    final capacity = (_hall?['capacity'] as num?)?.toInt() ?? 0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hallName, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              '${_schedule?['exam_name'] ?? 'Seat Plan'} • ${_allocations.length}/$capacity seated',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          if (_allocations.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppTheme.crimson),
              tooltip: 'Clear All Seats',
              onPressed: _confirmClearSeats,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppTheme.royalBlue,
        icon: const Icon(Icons.auto_fix_high_rounded, color: Colors.white),
        label: const Text('Auto-Allocate Seats', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: _showAutoAllocateSheet,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _allocations.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.event_seat_outlined, size: 54, color: AppTheme.textMuted),
                        const SizedBox(height: 12),
                        Text('No seats allocated yet', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap "Auto-Allocate Seats" to arrange students into columns and benches automatically.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildBenchGrid(),
    );
  }

  Widget _buildBenchGrid() {
    // Group allocations by column_no -> bench_no
    final grouped = <int, Map<int, List<Map<String, dynamic>>>>{};
    for (final raw in _allocations) {
      final a = Map<String, dynamic>.from(raw as Map);
      final col = (a['column_no'] as num?)?.toInt() ?? 1;
      final bench = (a['bench_no'] as num?)?.toInt() ?? 1;
      grouped.putIfAbsent(col, () => {});
      grouped[col]!.putIfAbsent(bench, () => []);
      grouped[col]![bench]!.add(a);
    }

    final sortedCols = grouped.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      itemCount: sortedCols.length,
      itemBuilder: (ctx, cIdx) {
        final colNo = sortedCols[cIdx];
        final benchesMap = grouped[colNo]!;
        final sortedBenches = benchesMap.keys.toList()..sort();

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Column $colNo',
                  style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                ),
                const SizedBox(height: 10),
                ...sortedBenches.map((benchNo) {
                  final seats = benchesMap[benchNo]!;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bench $benchNo', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.textMuted)),
                        const SizedBox(height: 6),
                        Row(
                          children: seats.map((st) {
                            return Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.royalBlue.withValues(alpha: 0.2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      st['seat_number']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      st['student_name']?.toString() ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '${st['class_name'] ?? ''} • #${st['roll_no'] ?? '-'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAutoAllocateSheet() {
    final selectedClassIds = <int>{};
    String strategy = 'alphabetical';
    final colsCtrl = TextEditingController(text: (_hall?['columns'] ?? 4).toString());
    final benchesCtrl = TextEditingController(text: (_hall?['benches_per_column'] ?? 5).toString());
    int studentsPerBench = ((_hall?['students_per_bench'] as num?)?.toInt() ?? 2).clamp(1, 3);
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: AppTheme.iosHandle()),
                const SizedBox(height: 14),
                Text('Auto-Allocate Exam Seats', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Text('Select Classes to Seat', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: widget.classes.map((c) {
                    final cid = (c['id'] as num?)?.toInt();
                    if (cid == null) return const SizedBox.shrink();
                    final selected = selectedClassIds.contains(cid);
                    return FilterChip(
                      label: Text(c['class_name']?.toString() ?? 'Class'),
                      selected: selected,
                      onSelected: (val) => setS(() {
                        if (val) {
                          selectedClassIds.add(cid);
                        } else {
                          selectedClassIds.remove(cid);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: strategy,
                  decoration: const InputDecoration(labelText: 'Seating Strategy', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'alphabetical', child: Text('Alphabetical (A–Z)')),
                    DropdownMenuItem(value: 'roll_no', child: Text('By Roll Number')),
                    DropdownMenuItem(value: 'interleave', child: Text('Interleave Classes (Anti-Cheating)')),
                    DropdownMenuItem(value: 'random', child: Text('Random Shuffle')),
                  ],
                  onChanged: (v) => setS(() => strategy = v ?? 'alphabetical'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: colsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Columns', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: benchesCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Benches/Col', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: studentsPerBench,
                        decoration: const InputDecoration(labelText: 'Per Bench', isDense: true),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1')),
                          DropdownMenuItem(value: 2, child: Text('2')),
                          DropdownMenuItem(value: 3, child: Text('3')),
                        ],
                        onChanged: (v) => setS(() => studentsPerBench = v ?? 2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: Text(submitting ? 'Allocating...' : 'Generate Seating Plan', style: const TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: submitting
                        ? null
                        : () async {
                            if (selectedClassIds.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please select at least one class.')),
                              );
                              return;
                            }
                            setS(() => submitting = true);
                            final res = await _api.autoAllocateExamSeats(
                              scheduleId: widget.scheduleId,
                              classIds: selectedClassIds.toList(),
                              strategy: strategy,
                              columns: int.tryParse(colsCtrl.text.trim()) ?? 4,
                              benchesPerColumn: int.tryParse(benchesCtrl.text.trim()) ?? 5,
                              studentsPerBench: studentsPerBench,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res.message),
                                  backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                ),
                              );
                              if (res.success) _loadSeats();
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmClearSeats() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Seat Plan'),
        content: const Text('Remove all student seat allocations from this hall schedule?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.crimson),
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await _api.clearExamHallSeats(widget.scheduleId);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res.message), backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson),
                );
                if (res.success) _loadSeats();
              }
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
