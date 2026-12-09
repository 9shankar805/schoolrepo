import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

enum TimetableViewMode { classRoutine, teacherRoutine }

class RoutineMakerScreen extends StatefulWidget {
  final int? initialClassId;
  final int? initialSectionId;

  const RoutineMakerScreen({
    Key? key,
    this.initialClassId,
    this.initialSectionId,
  }) : super(key: key);

  @override
  State<RoutineMakerScreen> createState() => _RoutineMakerScreenState();
}

class _RoutineMakerScreenState extends State<RoutineMakerScreen> {
  final ApiService _api = ApiService();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isMatrixView = true;

  TimetableViewMode _viewMode = TimetableViewMode.classRoutine;

  // Configuration data from backend
  List<dynamic> _classes = [];
  List<dynamic> _teachers = [];
  List<dynamic> _teacherMappings = [];
  List<dynamic> _cloneableSections = [];

  // Active selections
  int? _selectedClassId;
  int? _selectedSectionId;
  int? _selectedWeekday; // null = All Days, 1..7 = Monday..Sunday
  int? _selectedTeacherId; // for teacher workload perspective

  // Routines data
  List<dynamic> _routines = [];
  Map<String, dynamic>? _teacherTimetableData;
  final List<Map<String, dynamic>> _customMatrixPeriods = [];
  bool _hasCustomMatrixColumns = false;

  static const List<Map<String, dynamic>> _weekdays = [
    {'id': 1, 'name': 'Monday', 'short': 'Mon'},
    {'id': 2, 'name': 'Tuesday', 'short': 'Tue'},
    {'id': 3, 'name': 'Wednesday', 'short': 'Wed'},
    {'id': 4, 'name': 'Thursday', 'short': 'Thu'},
    {'id': 5, 'name': 'Friday', 'short': 'Fri'},
    {'id': 6, 'name': 'Saturday', 'short': 'Sat'},
    {'id': 7, 'name': 'Sunday', 'short': 'Sun'},
  ];

  static const List<Map<String, dynamic>> _palette = [
    {'name': 'Indigo', 'hex': '#4F46E5', 'color': Color(0xFF4F46E5)},
    {'name': 'Emerald', 'hex': '#059669', 'color': Color(0xFF059669)},
    {'name': 'Amber', 'hex': '#D97706', 'color': Color(0xFFD97706)},
    {'name': 'Crimson', 'hex': '#DC2626', 'color': Color(0xFFDC2626)},
    {'name': 'Purple', 'hex': '#7C3AED', 'color': Color(0xFF7C3AED)},
    {'name': 'Sky', 'hex': '#0284C7', 'color': Color(0xFF0284C7)},
    {'name': 'Rose', 'hex': '#DB2777', 'color': Color(0xFFDB2777)},
    {'name': 'Teal', 'hex': '#0D9488', 'color': Color(0xFF0D9488)},
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialConfig();
  }

  Future<void> _loadInitialConfig() async {
    setState(() => _isLoading = true);
    final configRes = await _api.getRoutineConfig();

    if (configRes.success && configRes.data != null) {
      final data = configRes.data!;
      _classes = (data['classes'] as List<dynamic>?) ?? [];
      _teachers = (data['teachers'] as List<dynamic>?) ?? [];
      _teacherMappings = (data['teacher_mappings'] as List<dynamic>?) ?? [];
      _cloneableSections = (data['cloneable_sections'] as List<dynamic>?) ?? [];

      // Auto-select Class & Section
      if (widget.initialClassId != null) {
        _selectedClassId = widget.initialClassId;
      } else if (_classes.isNotEmpty) {
        _selectedClassId = _classes.first['id'] as int?;
      }

      final currentClass = _getSelectedClass();
      final sections = (currentClass?['sections'] as List<dynamic>?) ?? [];

      if (widget.initialSectionId != null) {
        _selectedSectionId = widget.initialSectionId;
      } else if (sections.isNotEmpty) {
        _selectedSectionId = sections.first['id'] as int?;
      }

      if (_teachers.isNotEmpty) {
        _selectedTeacherId = _teachers.first['id'] as int?;
      }
    }

    await _fetchRoutines();
    setState(() => _isLoading = false);
  }

  Future<void> _fetchRoutines() async {
    if (_viewMode == TimetableViewMode.classRoutine) {
      if (_isMatrixView) {
        final activeDay = _selectedWeekday ?? 7; // Default Sunday in Master Matrix
        final res = await _api.getRoutines(weekday: activeDay);
        if (res.success && res.data != null) {
          setState(() => _routines = res.data!);
        } else {
          setState(() => _routines = []);
        }
        return;
      }

      if (_selectedClassId == null || _selectedSectionId == null) {
        setState(() => _routines = []);
        return;
      }

      final res = await _api.getRoutines(
        classId: _selectedClassId,
        sectionId: _selectedSectionId,
        weekday: _selectedWeekday,
      );

      if (res.success && res.data != null) {
        setState(() => _routines = res.data!);
      } else {
        setState(() => _routines = []);
      }
    } else {
      if (_selectedTeacherId == null) return;
      final res = await _api.getTeacherTimetable(_selectedTeacherId!);
      if (res.success && res.data != null) {
        setState(() {
          _teacherTimetableData = res.data!;
          _routines = (res.data!['slots'] as List<dynamic>?) ?? [];
        });
      } else {
        setState(() {
          _teacherTimetableData = null;
          _routines = [];
        });
      }
    }
  }

  Map<String, dynamic>? _getSelectedClass() {
    if (_selectedClassId == null) return null;
    return _classes.firstWhere(
      (c) => c['id'] == _selectedClassId,
      orElse: () => null,
    );
  }

  Map<String, dynamic>? _getSelectedSection() {
    final currentClass = _getSelectedClass();
    if (currentClass == null || _selectedSectionId == null) return null;
    final sections = (currentClass['sections'] as List<dynamic>?) ?? [];
    return sections.firstWhere(
      (s) => s['id'] == _selectedSectionId,
      orElse: () => null,
    );
  }

  List<dynamic> _getCoursesForSelectedClass() {
    final currentClass = _getSelectedClass();
    if (currentClass == null) return [];
    return (currentClass['courses'] as List<dynamic>?) ?? [];
  }

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return const Color(0xFF4F46E5);
    try {
      final buffer = StringBuffer();
      if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
      buffer.write(hexString.replaceFirst('#', ''));
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (_) {
      return const Color(0xFF4F46E5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkCard : Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Routine & Timetable Studio',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppTheme.dark,
              ),
            ),
            Text(
              _viewMode == TimetableViewMode.classRoutine
                  ? 'Master timetable matrix & period allocations'
                  : 'Faculty workload & weekly teaching schedules',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isMatrixView ? Icons.view_agenda_rounded : Icons.grid_on_rounded,
              color: AppTheme.primary,
            ),
            tooltip: _isMatrixView ? 'Switch to Timeline List' : 'Switch to Master Matrix',
            onPressed: () {
              setState(() => _isMatrixView = !_isMatrixView);
              _fetchRoutines();
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: isDark ? Colors.white : AppTheme.dark),
            tooltip: 'Refresh',
            onPressed: () async {
              setState(() => _isLoading = true);
              await _fetchRoutines();
              setState(() => _isLoading = false);
            },
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: isDark ? Colors.white : AppTheme.dark),
            onSelected: (val) {
              if (val == 'generator') {
                _showBellScheduleGeneratorModal();
              } else if (val == 'clone') {
                _showCloneSectionModal();
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'generator',
                child: Row(
                  children: [
                    Icon(Icons.auto_fix_high_rounded, size: 18, color: AppTheme.primary),
                    SizedBox(width: 10),
                    Text('Bell Schedule Generator'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clone',
                child: Row(
                  children: [
                    Icon(Icons.copy_all_rounded, size: 18, color: AppTheme.emerald),
                    SizedBox(width: 10),
                    Text('Clone from Section'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. Perspective Switcher & Selection Bar
                _buildControlHeader(),

                // 2. Weekday Pill Filter
                _buildWeekdayFilterBar(),

                // 3. Master Timetable Matrix or Timeline List
                Expanded(
                  child: (_isMatrixView && _viewMode == TimetableViewMode.classRoutine && _classes.isNotEmpty)
                      ? _buildMasterMatrixView()
                      : (_routines.isEmpty
                          ? _buildEmptyState()
                          : (_isMatrixView ? _buildMasterMatrixView() : _buildRoutineTimeline())),
                ),
              ],
            ),
      floatingActionButton: _viewMode == TimetableViewMode.classRoutine
          ? FloatingActionButton.extended(
        heroTag: null,
              onPressed: () => _showAddEditSlotModal(),
              backgroundColor: AppTheme.primary,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text(
                'Add Period Slot',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            )
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Header & Controls
  // ---------------------------------------------------------------------------
  Widget _buildControlHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.borderLight)),
      ),
      child: Column(
        children: [
          // View Mode Selector Segment
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.lightBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_viewMode != TimetableViewMode.classRoutine) {
                        setState(() => _viewMode = TimetableViewMode.classRoutine);
                        _fetchRoutines();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _viewMode == TimetableViewMode.classRoutine
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: _viewMode == TimetableViewMode.classRoutine
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 16,
                            color: _viewMode == TimetableViewMode.classRoutine
                                ? AppTheme.primary
                                : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Class Timetable',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: _viewMode == TimetableViewMode.classRoutine
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _viewMode == TimetableViewMode.classRoutine
                                  ? AppTheme.dark
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_viewMode != TimetableViewMode.teacherRoutine) {
                        setState(() => _viewMode = TimetableViewMode.teacherRoutine);
                        _fetchRoutines();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _viewMode == TimetableViewMode.teacherRoutine
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: _viewMode == TimetableViewMode.teacherRoutine
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.badge_rounded,
                            size: 16,
                            color: _viewMode == TimetableViewMode.teacherRoutine
                                ? AppTheme.primary
                                : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Teacher Workload',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: _viewMode == TimetableViewMode.teacherRoutine
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _viewMode == TimetableViewMode.teacherRoutine
                                  ? AppTheme.dark
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Dropdowns depending on Mode (hidden in Master Matrix view since all classes & sections are shown as rows)
          if (_viewMode == TimetableViewMode.classRoutine && !_isMatrixView) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                // Class Selector
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.lightBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: (() {
                      final uniqueClasses = <int, Map<String, dynamic>>{};
                      for (final c in _classes) {
                        if (c is Map && c['id'] != null) {
                          uniqueClasses[c['id'] as int] = Map<String, dynamic>.from(c);
                        }
                      }
                      final items = uniqueClasses.values.map<DropdownMenuItem<int>>((c) {
                        return DropdownMenuItem<int>(
                          value: c['id'] as int,
                          child: Text(
                            c['class_name'] ?? 'Class',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList();
                      final safeValue = uniqueClasses.containsKey(_selectedClassId)
                          ? _selectedClassId
                          : (uniqueClasses.isNotEmpty ? uniqueClasses.keys.first : null);

                      return DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: safeValue,
                          isExpanded: true,
                          hint: const Text('Select Class', style: TextStyle(fontSize: 13)),
                          items: items,
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedClassId = val;
                              final currentClass = _classes.firstWhere((c) => c['id'] == val, orElse: () => null);
                              final sections = (currentClass?['sections'] as List<dynamic>?) ?? [];
                              _selectedSectionId = sections.isNotEmpty ? sections.first['id'] as int? : null;
                            });
                            _fetchRoutines();
                          },
                        ),
                      );
                    })(),
                  ),
                ),
                const SizedBox(width: 8),

                // Section Selector
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.lightBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: (() {
                      final currentClass = _getSelectedClass();
                      final rawSections = (currentClass?['sections'] as List<dynamic>?) ?? [];
                      final uniqueSections = <int, Map<String, dynamic>>{};
                      for (final s in rawSections) {
                        if (s is Map && s['id'] != null) {
                          uniqueSections[s['id'] as int] = Map<String, dynamic>.from(s);
                        }
                      }
                      final items = uniqueSections.values.map<DropdownMenuItem<int>>((s) {
                        return DropdownMenuItem<int>(
                          value: s['id'] as int,
                          child: Text(
                            s['section_name'] ?? 'Sec',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList();
                      final safeValue = uniqueSections.containsKey(_selectedSectionId)
                          ? _selectedSectionId
                          : (uniqueSections.isNotEmpty ? uniqueSections.keys.first : null);

                      return DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: safeValue,
                          isExpanded: true,
                          hint: const Text('Section', style: TextStyle(fontSize: 13)),
                          items: items,
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() => _selectedSectionId = val);
                            _fetchRoutines();
                          },
                        ),
                      );
                    })(),
                  ),
                ),
              ],
            ),
          ] else if (_viewMode == TimetableViewMode.teacherRoutine) ...[
            const SizedBox(height: 12),
            // Teacher Selector
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.lightBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: (() {
                final uniqueTeachers = <int, Map<String, dynamic>>{};
                for (final t in _teachers) {
                  if (t is Map && t['id'] != null) {
                    uniqueTeachers[t['id'] as int] = Map<String, dynamic>.from(t);
                  }
                }
                final items = uniqueTeachers.values.map<DropdownMenuItem<int>>((t) {
                  return DropdownMenuItem<int>(
                    value: t['id'] as int,
                    child: Row(
                      children: [
                        const Icon(Icons.person_pin_rounded, size: 16, color: AppTheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          t['name'] ?? 'Teacher',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList();
                final safeValue = uniqueTeachers.containsKey(_selectedTeacherId)
                    ? _selectedTeacherId
                    : (uniqueTeachers.isNotEmpty ? uniqueTeachers.keys.first : null);

                return DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: safeValue,
                    isExpanded: true,
                    hint: const Text('Select Faculty Member', style: TextStyle(fontSize: 13)),
                    items: items,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _selectedTeacherId = val);
                      _fetchRoutines();
                    },
                  ),
                );
              })(),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Weekday Filter Pills
  // ---------------------------------------------------------------------------
  Widget _buildWeekdayFilterBar() {
    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          // All Week Pill
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                'All Days (${_routines.length})',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _selectedWeekday == null ? Colors.white : AppTheme.dark,
                ),
              ),
              selected: _selectedWeekday == null,
              selectedColor: AppTheme.primary,
              backgroundColor: Colors.white,
              onSelected: (val) {
                if (val) {
                  setState(() => _selectedWeekday = null);
                  _fetchRoutines();
                }
              },
            ),
          ),
          ..._weekdays.map((w) {
            final wId = w['id'] as int;
            final count = _routines.where((r) => r['weekday'] == wId).length;
            final isSelected = _selectedWeekday == wId;

            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  '${w['short']} ($count)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.dark,
                  ),
                ),
                selected: isSelected,
                selectedColor: AppTheme.primary,
                backgroundColor: Colors.white,
                onSelected: (val) {
                  setState(() => _selectedWeekday = val ? wId : null);
                  _fetchRoutines();
                },
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3A. Master Timetable Matrix View (Class & Section x Period Columns)
  // ---------------------------------------------------------------------------
  Widget _buildMasterMatrixView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const double headerHeight = 54;
    const double rowHeight = 76;
    const double leftColWidth = 148;
    const double periodColWidth = 132;
    const Color navyHeader = Color(0xFF0F172A);
    const Color breakHeader = Color(0xFFD97706);

    final activeDay = _selectedWeekday ?? 7;

    // Collect distinct sorted time slots across loaded routines, or fallback standard schedule
    final Map<String, Map<String, dynamic>> slotMap = {};
    for (final r in _routines) {
      final st = (r['start_time'] ?? '00:00').toString();
      final et = (r['end_time'] ?? '00:00').toString();
      final subj = (r['subject_name'] ?? '').toString().toLowerCase();
      final isBreak = r['is_break'] == true || subj.contains('tiffin') || subj.contains('break');
      final key = '$st|$et';
      slotMap.putIfAbsent(key, () => {'start': st, 'end': et, 'is_break': isBreak});
    }

    if (_hasCustomMatrixColumns && _customMatrixPeriods.isNotEmpty) {
      for (final cp in _customMatrixPeriods) {
        final key = '${cp['start']}|${cp['end']}';
        slotMap[key] = Map<String, dynamic>.from(cp);
      }
    } else {
      if (slotMap.isEmpty) {
        for (final def in [
          {'start': '09:00', 'end': '09:45', 'is_break': false},
          {'start': '09:45', 'end': '10:30', 'is_break': false},
          {'start': '10:30', 'end': '11:15', 'is_break': false},
          {'start': '11:15', 'end': '11:45', 'is_break': true},
          {'start': '11:45', 'end': '12:30', 'is_break': false},
          {'start': '12:30', 'end': '13:15', 'is_break': false},
        ]) {
          slotMap['${def['start']}|${def['end']}'] = Map<String, dynamic>.from(def);
        }
      }

      for (final cp in _customMatrixPeriods) {
        final key = '${cp['start']}|${cp['end']}';
        slotMap.putIfAbsent(key, () => Map<String, dynamic>.from(cp));
      }
    }

    final List<Map<String, dynamic>> periods = slotMap.values.toList()
      ..sort((a, b) => (a['start'] as String).compareTo(b['start'] as String));

    // Build Class & Section rows (in Class Routine mode) or Day rows (in Teacher mode)
    final bool isClassMode = _viewMode == TimetableViewMode.classRoutine;
    final List<Map<String, dynamic>> rows = [];

    if (isClassMode) {
      for (final c in _classes) {
        final classId = (c['id'] as num?)?.toInt();
        final className = (c['class_name'] ?? c['name'] ?? 'Class').toString();
        final sections = (c['sections'] as List<dynamic>?) ?? [];
        if (sections.isEmpty) {
          rows.add({
            'class_id': classId,
            'section_id': null,
            'class_name': className,
            'section_name': '',
            'key': '$classId|0',
          });
        } else {
          for (final s in sections) {
            final secId = (s['id'] as num?)?.toInt();
            final secName = (s['section_name'] ?? s['name'] ?? '').toString();
            rows.add({
              'class_id': classId,
              'section_id': secId,
              'class_name': className,
              'section_name': secName,
              'key': '$classId|$secId',
            });
          }
        }
      }
    } else {
      final hasSat = _routines.any((r) => (r['weekday'] as int?) == 6);
      for (final dayNum in [7, 1, 2, 3, 4, 5, if (hasSat) 6]) {
        final dayMeta = _weekdays.firstWhere(
          (w) => w['id'] == dayNum,
          orElse: () => {'short': 'D$dayNum', 'name': 'Day $dayNum'},
        );
        rows.add({
          'weekday': dayNum,
          'class_name': dayMeta['name'],
          'section_name': '',
          'key': '$dayNum',
        });
      }
    }

    // Lookup cell -> routine slot
    final Map<String, dynamic> cellLookup = {};
    for (final r in _routines) {
      final st = (r['start_time'] ?? '00:00').toString();
      final et = (r['end_time'] ?? '00:00').toString();
      if (isClassMode) {
        final cid = (r['class_id'] as num?)?.toInt() ?? 0;
        final sid = (r['section_id'] as num?)?.toInt() ?? 0;
        cellLookup['$cid|$sid|$st|$et'] = r;
      } else {
        final w = (r['weekday'] as int?) ?? 1;
        cellLookup['$w|$st|$et'] = r;
      }
    }

    // Label period numbers (excluding breaks or sequential)
    int periodCounter = 0;
    final List<String> periodLabels = periods.map((p) {
      if (p['is_break'] == true) return 'TIFFIN';
      periodCounter++;
      return 'PERIOD $periodCounter';
    }).toList();

    return RefreshIndicator(
      onRefresh: _fetchRoutines,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pinned Left Column: CLASS & SECTION
              SizedBox(
                width: leftColWidth,
                child: Column(
                  children: [
                    Container(
                      height: headerHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: navyHeader,
                        border: Border(
                          right: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                      ),
                      child: Text(
                        isClassMode ? 'CLASS & SECTION' : 'WEEKDAY',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    ...rows.map((row) {
                      final clsName = row['class_name'].toString();
                      final secName = row['section_name'].toString();
                      return Container(
                        height: rowHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : Colors.white,
                          border: Border(
                            right: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                            bottom: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                clsName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            if (secName.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.primary.withValues(alpha: 0.22)
                                      : const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Sec $secName',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Horizontally Scrollable Period Columns
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Period Header Row
                      Row(
                        children: [
                          ...List.generate(periods.length, (pIdx) {
                            final p = periods[pIdx];
                            final isBreak = p['is_break'] == true;
                            return InkWell(
                              onTap: isClassMode ? () => _showMatrixColumnOptions(periods, pIdx) : null,
                              child: Container(
                                width: periodColWidth,
                                height: headerHeight,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isBreak ? breakHeader : navyHeader,
                                  border: Border(
                                    right: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                                    bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (isBreak) ...[
                                          const Icon(Icons.free_breakfast_rounded, size: 12, color: Colors.white),
                                          const SizedBox(width: 4),
                                        ],
                                        Text(
                                          periodLabels[pIdx],
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${p['start']}–${p['end']}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.white.withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          if (isClassMode)
                            InkWell(
                              onTap: () => _showAddMatrixPeriodModal(periods, periodCounter + 1),
                              child: Container(
                                width: 110,
                                height: headerHeight,
                                decoration: BoxDecoration(
                                  color: navyHeader,
                                  border: Border(
                                    bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_circle_outline_rounded, size: 15, color: Colors.white),
                                    SizedBox(width: 5),
                                    Text(
                                      'Period',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),

                      // Matrix Body Rows
                      ...rows.map((row) {
                        return Row(
                          children: periods.map((p) {
                            final st = p['start'] as String;
                            final et = p['end'] as String;
                            final isBreak = p['is_break'] == true;
                            final slot = cellLookup['${row['key']}|$st|$et'];

                            if (isBreak && slot == null) {
                              return Container(
                                width: periodColWidth,
                                height: rowHeight,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? breakHeader.withValues(alpha: 0.08)
                                      : const Color(0xFFFFFBEB),
                                  border: Border(
                                    right: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                    bottom: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isDark ? AppTheme.darkCard : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: breakHeader.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.free_breakfast_rounded, size: 13, color: breakHeader),
                                        SizedBox(width: 4),
                                        Text(
                                          'Tiffin Break',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: breakHeader,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }

                            if (slot == null) {
                              return Container(
                                width: periodColWidth,
                                height: rowHeight,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.darkCard : Colors.white,
                                  border: Border(
                                    right: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                    bottom: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: isClassMode
                                    ? InkWell(
                                        onTap: () {
                                          setState(() {
                                            _selectedClassId = row['class_id'] as int?;
                                            _selectedSectionId = row['section_id'] as int?;
                                          });
                                          _showAddEditSlotModal(
                                            prefillWeekday: activeDay,
                                            prefillStartTime: st,
                                            prefillEndTime: et,
                                            isMatrixCell: true,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: isDark ? AppTheme.darkSurface : Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: const Center(
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.add_rounded, size: 13, color: AppTheme.textMuted),
                                                SizedBox(width: 3),
                                                Text(
                                                  'Assign',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: AppTheme.textMuted,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    : const Center(
                                        child: Text('Free', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                      ),
                              );
                            }

                            final subject = (slot['subject_name'] ?? 'Subject').toString();
                            final subLabel = isClassMode
                                ? (slot['teacher_name'] ?? 'TBA').toString()
                                : '${slot['class_name'] ?? ''} ${slot['section_name'] ?? ''}'.trim();
                            final room = (slot['room'] ?? '').toString();

                            return Container(
                              width: periodColWidth,
                              height: rowHeight,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.darkCard : Colors.white,
                                border: Border(
                                  right: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                  bottom: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: InkWell(
                                onTap: isClassMode
                                    ? () {
                                        setState(() {
                                          _selectedClassId = row['class_id'] as int?;
                                          _selectedSectionId = row['section_id'] as int?;
                                        });
                                        _showAddEditSlotModal(slot: slot, isMatrixCell: true);
                                      }
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      subject,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Icon(Icons.person_outline_rounded, size: 12, color: AppTheme.primary),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            subLabel.isEmpty ? 'TBA' : subLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: isDark ? Colors.white70 : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (room.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.meeting_room_outlined,
                                            size: 11.5,
                                            color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              room,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w500,
                                                color: isDark ? Colors.white54 : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _addMinutes(String hhmm, int mins) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '9') ?? 9;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final total = h * 60 + m + mins;
    final nh = (total ~/ 60) % 24;
    final nm = total % 60;
    return '${nh.toString().padLeft(2, '0')}:${nm.toString().padLeft(2, '0')}';
  }

  void _insertMatrixPeriodAt(List<Map<String, dynamic>> currentPeriods, int insertIndex, {bool isBreak = false, int durationMins = 45}) {
    final base = currentPeriods.map((e) => Map<String, dynamic>.from(e)).toList();
    String newStart;
    if (insertIndex <= 0) {
      newStart = base.isNotEmpty ? _addMinutes(base.first['start'].toString(), -durationMins) : '08:15';
    } else if (insertIndex >= base.length) {
      newStart = base.isNotEmpty ? base.last['end'].toString() : '13:15';
    } else {
      newStart = base[insertIndex - 1]['end'].toString();
      // Shift subsequent columns forward so there is no overlap
      for (int i = insertIndex; i < base.length; i++) {
        base[i]['start'] = _addMinutes(base[i]['start'].toString(), durationMins);
        base[i]['end'] = _addMinutes(base[i]['end'].toString(), durationMins);
      }
    }
    base.insert(insertIndex.clamp(0, base.length), {
      'start': newStart,
      'end': _addMinutes(newStart, durationMins),
      'is_break': isBreak,
    });
    setState(() {
      _hasCustomMatrixColumns = true;
      _customMatrixPeriods
        ..clear()
        ..addAll(base);
    });
  }

  void _showMatrixColumnOptions(List<Map<String, dynamic>> currentPeriods, int pIdx) {
    final col = currentPeriods[pIdx];
    final stCtrl = TextEditingController(text: col['start'].toString());
    final etCtrl = TextEditingController(text: col['end'].toString());
    bool isBreak = col['is_break'] == true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.viewInsetsOf(ctx).bottom + 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Column ${pIdx + 1} (${col['start']}–${col['end']})',
                  style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.arrow_back_rounded, size: 15),
                        label: const Text('Insert Before', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _insertMatrixPeriodAt(currentPeriods, pIdx);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                        label: const Text('Insert After', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _insertMatrixPeriodAt(currentPeriods, pIdx + 1);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stCtrl,
                        decoration: const InputDecoration(labelText: 'Start (HH:MM)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: etCtrl,
                        decoration: const InputDecoration(labelText: 'End (HH:MM)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tiffin / Break Column', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  value: isBreak,
                  activeColor: const Color(0xFFD97706),
                  onChanged: (v) => setS(() => isBreak = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (currentPeriods.length > 1)
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: AppTheme.crimson),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Remove'),
                        onPressed: () {
                          final updated = currentPeriods.map((e) => Map<String, dynamic>.from(e)).toList()
                            ..removeAt(pIdx);
                          setState(() {
                            _hasCustomMatrixColumns = true;
                            _customMatrixPeriods
                              ..clear()
                              ..addAll(updated);
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () {
                        final updated = currentPeriods.map((e) => Map<String, dynamic>.from(e)).toList();
                        updated[pIdx]['start'] = stCtrl.text.trim();
                        updated[pIdx]['end'] = etCtrl.text.trim();
                        updated[pIdx]['is_break'] = isBreak;
                        setState(() {
                          _hasCustomMatrixColumns = true;
                          _customMatrixPeriods
                            ..clear()
                            ..addAll(updated);
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Update Column'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddMatrixPeriodModal(List<Map<String, dynamic>> currentPeriods, int nextPeriodNum) {
    final breakIdx = currentPeriods.indexWhere((p) => p['is_break'] == true);
    String placement = 'after_last'; // 'before_tiffin' | 'after_last'

    final lastEnd = currentPeriods.isNotEmpty
        ? (currentPeriods.last['end']?.toString() ?? '13:15')
        : '13:15';
    final startCtrl = TextEditingController(text: lastEnd);
    final endCtrl = TextEditingController(text: _addMinutes(lastEnd, 45));
    bool isBreak = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Add Period $nextPeriodNum Column'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (breakIdx >= 0) ...[
                const Text('Placement', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Before Tiffin', style: TextStyle(fontSize: 11.5)),
                        selected: placement == 'before_tiffin',
                        onSelected: (_) {
                          final prevEnd = breakIdx > 0
                              ? currentPeriods[breakIdx - 1]['end'].toString()
                              : _addMinutes(currentPeriods[breakIdx]['start'].toString(), -45);
                          setS(() {
                            placement = 'before_tiffin';
                            startCtrl.text = prevEnd;
                            endCtrl.text = _addMinutes(prevEnd, 45);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('After Last', style: TextStyle(fontSize: 11.5)),
                        selected: placement == 'after_last',
                        onSelected: (_) {
                          setS(() {
                            placement = 'after_last';
                            startCtrl.text = lastEnd;
                            endCtrl.text = _addMinutes(lastEnd, 45);
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: startCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Start (HH:MM)',
                        hintText: '13:15',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: endCtrl,
                      decoration: const InputDecoration(
                        labelText: 'End (HH:MM)',
                        hintText: '14:00',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tiffin / Break Column', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                value: isBreak,
                activeColor: const Color(0xFFD97706),
                onChanged: (v) => setS(() => isBreak = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text('Add Period $nextPeriodNum'),
              onPressed: () {
                if (placement == 'before_tiffin' && breakIdx >= 0) {
                  Navigator.pop(ctx);
                  _insertMatrixPeriodAt(currentPeriods, breakIdx, isBreak: isBreak);
                  return;
                }
                final st = startCtrl.text.trim();
                final et = endCtrl.text.trim();
                if (st.isEmpty || et.isEmpty) return;
                final updated = currentPeriods.map((e) => Map<String, dynamic>.from(e)).toList()
                  ..add({
                    'start': st,
                    'end': et,
                    'is_break': isBreak,
                  });
                setState(() {
                  _hasCustomMatrixColumns = true;
                  _customMatrixPeriods
                    ..clear()
                    ..addAll(updated);
                });
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3B. Main Routine Timeline
  // ---------------------------------------------------------------------------
  Widget _buildRoutineTimeline() {
    // Group routines by weekday for clean presentation
    final Map<int, List<dynamic>> grouped = {};
    for (var r in _routines) {
      final w = (r['weekday'] as int?) ?? 1;
      grouped.putIfAbsent(w, () => []).add(r);
    }

    final sortedDays = grouped.keys.toList()..sort();

    return RefreshIndicator(
      onRefresh: _fetchRoutines,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
        itemCount: sortedDays.length,
        itemBuilder: (ctx, dIdx) {
          final dayNum = sortedDays[dIdx];
          final daySlots = grouped[dayNum]!;
          daySlots.sort((a, b) => (a['start_time'] ?? '').compareTo(b['start_time'] ?? ''));

          final dayMeta = _weekdays.firstWhere(
            (w) => w['id'] == dayNum,
            orElse: () => {'name': 'Day $dayNum'},
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day Header
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        dayMeta['name'] as String,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${daySlots.length} Periods Scheduled',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const Spacer(),
                    if (_viewMode == TimetableViewMode.classRoutine)
                      InkWell(
                        onTap: () => _showAddEditSlotModal(prefillWeekday: dayNum),
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Row(
                            children: [
                              Icon(Icons.add_circle_outline_rounded, size: 14, color: AppTheme.primary),
                              SizedBox(width: 4),
                              Text('Add Period', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Slot Cards
              ...daySlots.asMap().entries.map((entry) {
                final slotIndex = entry.key;
                final slot = entry.value;
                return _buildSlotCard(slot, slotIndex + 1);
              }).toList(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSlotCard(dynamic slot, int periodNum) {
    final slotColor = _parseColor(slot['color']);
    final startTime = slot['start_time'] ?? '00:00';
    final endTime = slot['end_time'] ?? '00:00';
    final subject = slot['subject_name'] ?? 'General Subject';
    final teacher = slot['teacher_name'] ?? 'TBA';
    final room = slot['room'] ?? 'N/A';
    final className = slot['class_name'] ?? '';
    final sectionName = slot['section_name'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Color Bar
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: slotColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Period & Timing Column
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: slotColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'P$periodNum',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: slotColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    startTime,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.dark,
                    ),
                  ),
                  Text(
                    endTime,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),
            Container(width: 1, color: AppTheme.borderLight, margin: const EdgeInsets.symmetric(vertical: 10)),
            const SizedBox(width: 12),

            // Subject & Faculty Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      subject,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.dark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Teacher line
                    Row(
                      children: [
                        const Icon(Icons.person_rounded, size: 14, color: AppTheme.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            teacher,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.dark,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Room & Class chips
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.lightBg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.meeting_room_outlined, size: 11, color: AppTheme.textMuted),
                              const SizedBox(width: 3),
                              Text(
                                room,
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.dark),
                              ),
                            ],
                          ),
                        ),
                        if (_viewMode == TimetableViewMode.teacherRoutine && className.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.emeraldLight,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '$className - $sectionName',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.emerald),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Edit & Delete Action Buttons (Class Routine Mode)
            if (_viewMode == TimetableViewMode.classRoutine)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.textMuted),
                      tooltip: 'Edit Slot',
                      onPressed: () => _showAddEditSlotModal(slot: slot),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.crimson),
                      tooltip: 'Remove Slot',
                      onPressed: () => _confirmDeleteSlot(slot['id'] as int, subject),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Empty State with Setup Helpers
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                size: 48,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No Timetable Periods Configured',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.dark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _viewMode == TimetableViewMode.classRoutine
                  ? 'Build your class timetable quickly by generating standard period slots, cloning from an existing section, or adding single periods.'
                  : 'No teaching routine periods scheduled for this faculty member in the current academic session.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            if (_viewMode == TimetableViewMode.classRoutine) ...[
              ElevatedButton.icon(
                onPressed: _showBellScheduleGeneratorModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18, color: Colors.white),
                label: Text(
                  'Auto-Generate Bell Schedule',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _showCloneSectionModal,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  side: const BorderSide(color: AppTheme.borderLight),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 18, color: AppTheme.dark),
                label: Text(
                  'Clone from Another Section',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.dark,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Add / Edit Slot Bottom Sheet Modal
  // ---------------------------------------------------------------------------
  void _showAddEditSlotModal({dynamic slot, int? prefillWeekday, String? prefillStartTime, String? prefillEndTime, bool isMatrixCell = false}) {
    final isEdit = slot != null;
    final slotId = isEdit ? (slot['id'] as int) : null;

    int currentWeekday = slot != null
        ? (slot['weekday'] as int? ?? 1)
        : (prefillWeekday ?? (_selectedWeekday ?? 1));

    String startTimeStr = slot != null ? (slot['start_time'] ?? '09:00') : (prefillStartTime ?? '09:00');
    String endTimeStr = slot != null ? (slot['end_time'] ?? '09:45') : (prefillEndTime ?? '09:45');

    final courses = _getCoursesForSelectedClass();
    int? currentCourseId = slot != null
        ? (slot['course_id'] as int?)
        : (courses.isNotEmpty ? courses.first['id'] as int? : null);

    // Auto-map teacher if mapping exists and teacher is not set
    int? currentTeacherId = slot != null ? (slot['teacher_id'] as int?) : null;
    if (currentTeacherId == null && currentCourseId != null) {
      final mapping = _teacherMappings.firstWhere(
        (m) =>
            m['class_id'] == _selectedClassId &&
            m['section_id'] == _selectedSectionId &&
            m['course_id'] == currentCourseId,
        orElse: () => null,
      );
      if (mapping != null && mapping['teacher_id'] != null) {
        currentTeacherId = mapping['teacher_id'] as int?;
      }
    }

    final roomController = TextEditingController(text: slot != null ? (slot['room'] ?? '') : '');
    String selectedHexColor = slot != null ? (slot['color'] ?? '#4F46E5') : '#4F46E5';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
            final fieldBg = isDark ? AppTheme.darkSurface : AppTheme.lightBg;
            final fieldBorder = isDark ? AppTheme.darkBorder : AppTheme.borderLight;
            final clsName = (_getSelectedClass()?['class_name'] ?? _getSelectedClass()?['name'] ?? 'Class').toString();
            final secName = (_getSelectedSection()?['section_name'] ?? _getSelectedSection()?['name'] ?? '').toString();
            final dayName = _weekdays.firstWhere((w) => w['id'] == currentWeekday, orElse: () => {'name': 'Day'})['name'].toString();

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dark Navy Header matching Master Timetable Matrix
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 14, 16),
                      color: const Color(0xFF0F172A),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.edit_note_rounded, color: Color(0xFFFBBF24), size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Assign Subject & Teacher',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${secName.isNotEmpty ? '$clsName Section $secName' : clsName} • $dayName ($startTimeStr–$endTimeStr)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white70),
                            onPressed: () => Navigator.pop(modalCtx),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                    // Subject / Course *
                    RichText(
                      text: TextSpan(
                        text: 'Subject / Course ',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppTheme.dark,
                        ),
                        children: const [
                          TextSpan(text: '*', style: TextStyle(color: AppTheme.crimson)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: fieldBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: (() {
                          final uniqueCourses = <int, Map<String, dynamic>>{};
                          for (final co in courses) {
                            if (co is Map && co['id'] != null) {
                              uniqueCourses[co['id'] as int] = Map<String, dynamic>.from(co);
                            }
                          }
                          final items = uniqueCourses.values.map<DropdownMenuItem<int>>((co) {
                            return DropdownMenuItem<int>(
                              value: co['id'] as int,
                              child: Text(co['course_name'] ?? 'Subject', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            );
                          }).toList();
                          final safeVal = uniqueCourses.containsKey(currentCourseId) ? currentCourseId : null;

                          return DropdownButton<int>(
                            value: safeVal,
                            isExpanded: true,
                            hint: const Text('Choose Subject'),
                            items: items,
                            onChanged: (val) {
                              setModalState(() {
                                currentCourseId = val;
                                final map = _teacherMappings.firstWhere(
                                  (m) =>
                                      m['class_id'] == _selectedClassId &&
                                      m['section_id'] == _selectedSectionId &&
                                      m['course_id'] == val,
                                  orElse: () => null,
                                );
                                if (map != null && map['teacher_id'] != null) {
                                  currentTeacherId = map['teacher_id'] as int?;
                                }
                              });
                            },
                          );
                        })(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Faculty / Teacher (Second for fast assignment)
                    Text('Assigned Teacher / Faculty', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: fieldBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: (() {
                          final uniqueTeachers = <int, Map<String, dynamic>>{};
                          for (final t in _teachers) {
                            if (t is Map && t['id'] != null) {
                              uniqueTeachers[t['id'] as int] = Map<String, dynamic>.from(t);
                            }
                          }
                          final items = [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('To Be Announced (TBA)', style: TextStyle(color: AppTheme.textMuted)),
                            ),
                            ...uniqueTeachers.values.map<DropdownMenuItem<int?>>((t) {
                              return DropdownMenuItem<int?>(
                                value: t['id'] as int?,
                                child: Text(t['name'] ?? 'Teacher', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              );
                            }),
                          ];
                          final safeVal = (currentTeacherId != null && uniqueTeachers.containsKey(currentTeacherId))
                              ? currentTeacherId
                              : null;

                          return DropdownButton<int?>(
                            value: safeVal,
                            isExpanded: true,
                            hint: const Text('Select Teacher (Optional)'),
                            items: items,
                            onChanged: (val) => setModalState(() => currentTeacherId = val),
                          );
                        })(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (currentTeacherId != null)
                      (() {
                        final clash = _routines.firstWhere(
                          (r) =>
                              (r['teacher_id'] as num?)?.toInt() == currentTeacherId &&
                              (r['weekday'] as num?)?.toInt() == currentWeekday &&
                              (r['start_time'] ?? '').toString() == startTimeStr &&
                              ((r['class_id'] as num?)?.toInt() != _selectedClassId ||
                                  (r['section_id'] as num?)?.toInt() != _selectedSectionId),
                          orElse: () => null,
                        );
                        if (clash == null) return const SizedBox.shrink();
                        final tName = (_teachers.firstWhere(
                              (t) => (t['id'] as num?)?.toInt() == currentTeacherId,
                              orElse: () => {'name': 'Selected teacher'},
                            )['name'] ??
                            'Selected teacher')
                            .toString();
                        final otherClass = '${clash['class_name'] ?? 'Another class'} ${clash['section_name'] ?? ''}'.trim();
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.crimson.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.crimson.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, size: 18, color: AppTheme.crimson),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Warning: $tName is already assigned to $otherClass in this period!',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.crimson),
                                ),
                              ),
                            ],
                          ),
                        );
                      })(),
                    const SizedBox(height: 4),

                    if (!isMatrixCell) ...[
                    // Day of the Week Picker
                    Text('Day of Week', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: fieldBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: currentWeekday,
                          isExpanded: true,
                          items: _weekdays.map<DropdownMenuItem<int>>((w) {
                            return DropdownMenuItem<int>(
                              value: w['id'] as int,
                              child: Text(w['name'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setModalState(() => currentWeekday = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Start Time & End Time
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Start Time (24h)', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final parts = startTimeStr.split(':');
                                  final initialTime = TimeOfDay(
                                    hour: int.tryParse(parts[0]) ?? 9,
                                    minute: int.tryParse(parts[1]) ?? 0,
                                  );
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: initialTime,
                                  );
                                  if (picked != null) {
                                    final h = picked.hour.toString().padLeft(2, '0');
                                    final m = picked.minute.toString().padLeft(2, '0');
                                    setModalState(() => startTimeStr = '$h:$m');
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: fieldBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: fieldBorder),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(startTimeStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const Icon(Icons.access_time_rounded, size: 16, color: AppTheme.primary),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('End Time (24h)', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final parts = endTimeStr.split(':');
                                  final initialTime = TimeOfDay(
                                    hour: int.tryParse(parts[0]) ?? 9,
                                    minute: int.tryParse(parts[1]) ?? 45,
                                  );
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: initialTime,
                                  );
                                  if (picked != null) {
                                    final h = picked.hour.toString().padLeft(2, '0');
                                    final m = picked.minute.toString().padLeft(2, '0');
                                    setModalState(() => endTimeStr = '$h:$m');
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: fieldBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: fieldBorder),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(endTimeStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const Icon(Icons.access_time_rounded, size: 16, color: AppTheme.primary),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ],

                    // Room (Optional)
                    Text('Room (Optional)', style: GoogleFonts.plusJakartaSans(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: roomController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Room 101, Lab A',
                        filled: true,
                        fillColor: fieldBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: fieldBorder)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: fieldBorder)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (!isMatrixCell) ...[
                    // Color Palette Selector
                    Text('Subject Color Tag', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: _palette.map((item) {
                        final hex = item['hex'] as String;
                        final color = item['color'] as Color;
                        final isChosen = selectedHexColor.toUpperCase() == hex.toUpperCase();

                        return GestureDetector(
                          onTap: () => setModalState(() => selectedHexColor = hex),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: isChosen ? Border.all(color: AppTheme.dark, width: 2.5) : null,
                            ),
                            child: isChosen ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    ],

                    // Action Row: Clear Slot (if edit) + Cancel + Apply to Routine
                    SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          if (isEdit && slotId != null) ...[
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.crimson,
                                backgroundColor: AppTheme.crimson.withValues(alpha: 0.08),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded, size: 16),
                              label: const Text('Clear Slot', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              onPressed: () async {
                                Navigator.pop(modalCtx);
                                await _api.deleteRoutine(slotId);
                                await _fetchRoutines();
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => Navigator.pop(modalCtx),
                            child: const Text('Cancel', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: _isSaving
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check_rounded, size: 16),
                              label: Text(
                                isEdit ? 'Apply to Routine' : 'Apply to Routine',
                                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                              onPressed: _isSaving
                                  ? null
                                  : () async {
                                      if (currentCourseId == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Please select a subject.')),
                                        );
                                        return;
                                      }

                                      final payload = {
                                        'class_id': _selectedClassId,
                                        'section_id': _selectedSectionId,
                                        'course_id': currentCourseId,
                                        'teacher_id': currentTeacherId,
                                        'weekday': currentWeekday,
                                        'start': startTimeStr,
                                        'end': endTimeStr,
                                        'room': roomController.text.trim(),
                                        'color': selectedHexColor,
                                      };

                                      Navigator.pop(modalCtx);
                                      await _executeSaveRoutine(isEdit: isEdit, slotId: slotId, payload: payload);
                                    },
                            ),
                          ),
                        ],
                      ),
                    ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _executeSaveRoutine({
    required bool isEdit,
    int? slotId,
    required Map<String, dynamic> payload,
    bool forceOverride = false,
  }) async {
    setState(() => _isSaving = true);

    final res = isEdit
        ? await _api.updateRoutine(slotId!, payload, forceOverride: forceOverride)
        : await _api.createRoutine(payload, forceOverride: forceOverride);

    setState(() => _isSaving = false);

    if (res.success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message),
            backgroundColor: AppTheme.emerald,
          ),
        );
      }
      _fetchRoutines();
    } else {
      // Check if it was a timetable clash / conflict
      final conflictData = res.data;
      if (conflictData != null && conflictData['conflict'] == true) {
        _showConflictDialog(
          conflictMessage: res.message,
          onOverride: () async {
            await _executeSaveRoutine(
              isEdit: isEdit,
              slotId: slotId,
              payload: payload,
              forceOverride: true,
            );
          },
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(res.message),
              backgroundColor: AppTheme.crimson,
            ),
          );
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 6. Conflict Detection Dialog with Force Override
  // ---------------------------------------------------------------------------
  void _showConflictDialog({
    required String conflictMessage,
    required VoidCallback onOverride,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppTheme.crimson, size: 28),
              const SizedBox(width: 8),
              Text(
                'Schedule Clash Detected',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppTheme.crimson,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                conflictMessage,
                style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.dark),
              ),
              const SizedBox(height: 14),
              const Text(
                'Would you like to adjust the period timing or force override the timetable slot?',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Adjust Schedule', style: TextStyle(color: AppTheme.dark, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.crimson,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                onOverride();
              },
              child: const Text('Force Override', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 7. Universal Bell Schedule & Period Generator Modal
  // ---------------------------------------------------------------------------
  void _showBellScheduleGeneratorModal() {
    String startTime = '09:00';
    int periodDuration = 45;
    int periodCount = 7;
    int breakAfter = 4;
    int breakDuration = 30;
    bool replaceExisting = false;
    List<int> selectedDays = [1, 2, 3, 4, 5, 6]; // Monday to Saturday

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_fix_high_rounded, color: AppTheme.primary, size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'Bell Schedule Generator',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.dark,
                              ),
                            ),
                          ],
                        ),
                        IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(modalCtx)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Rapidly establish standard class period slots across your academic week.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 16),

                    // Working Days Selection
                    Text('Active Weekdays', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: _weekdays.map((w) {
                        final id = w['id'] as int;
                        final isChecked = selectedDays.contains(id);
                        return FilterChip(
                          label: Text(w['short'] as String, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isChecked ? Colors.white : AppTheme.dark)),
                          selected: isChecked,
                          selectedColor: AppTheme.primary,
                          backgroundColor: AppTheme.lightBg,
                          onSelected: (val) {
                            setModalState(() {
                              if (val) {
                                selectedDays.add(id);
                              } else {
                                if (selectedDays.length > 1) selectedDays.remove(id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Start Time & Duration
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('School Start Time', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final parts = startTime.split(':');
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay(hour: int.tryParse(parts[0]) ?? 9, minute: int.tryParse(parts[1]) ?? 0),
                                  );
                                  if (picked != null) {
                                    setModalState(() => startTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.lightBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppTheme.borderLight),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(startTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const Icon(Icons.access_time_rounded, size: 16, color: AppTheme.primary),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Period Duration', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.lightBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.borderLight),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: periodDuration,
                                    isExpanded: true,
                                    items: [30, 35, 40, 45, 50, 55, 60].map<DropdownMenuItem<int>>((d) {
                                      return DropdownMenuItem<int>(
                                        value: d,
                                        child: Text('$d mins', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => periodDuration = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Number of Periods & Recess Break
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Periods / Day', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.lightBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.borderLight),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: periodCount,
                                    isExpanded: true,
                                    items: [4, 5, 6, 7, 8, 9, 10].map<DropdownMenuItem<int>>((cnt) {
                                      return DropdownMenuItem<int>(
                                        value: cnt,
                                        child: Text('$cnt Periods', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => periodCount = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Recess Duration', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.lightBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.borderLight),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: breakDuration,
                                    isExpanded: true,
                                    items: [15, 20, 25, 30, 40, 45].map<DropdownMenuItem<int>>((b) {
                                      return DropdownMenuItem<int>(
                                        value: b,
                                        child: Text('$b mins', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) setModalState(() => breakDuration = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Recess Break After Period
                    Text('Insert Recess Break After Period', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.lightBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: breakAfter,
                          isExpanded: true,
                          items: [2, 3, 4, 5, 6].map<DropdownMenuItem<int>>((p) {
                            return DropdownMenuItem<int>(
                              value: p,
                              child: Text('After Period $p', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setModalState(() => breakAfter = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Overwrite toggle
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: replaceExisting,
                      activeColor: AppTheme.crimson,
                      title: const Text('Replace existing periods for chosen days', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      onChanged: (val) => setModalState(() => replaceExisting = val ?? false),
                    ),
                    const SizedBox(height: 20),

                    // Generate Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          Navigator.pop(modalCtx);
                          setState(() => _isLoading = true);

                          final payload = {
                            'class_id': _selectedClassId,
                            'section_id': _selectedSectionId,
                            'weekdays': selectedDays,
                            'start_time': startTime,
                            'period_duration': periodDuration,
                            'period_count': periodCount,
                            'break_after_period': breakAfter,
                            'break_duration': breakDuration,
                            'replace_existing': replaceExisting,
                          };

                          final res = await _api.generatePeriodSchedule(payload);
                          setState(() => _isLoading = false);

                          if (res.success) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res.message),
                                  backgroundColor: AppTheme.emerald,
                                ),
                              );
                            }
                            _fetchRoutines();
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res.message),
                                  backgroundColor: AppTheme.crimson,
                                ),
                              );
                            }
                          }
                        },
                        child: Text(
                          'Generate Timetable Framework',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 8. Clone Routine From Another Section Modal
  // ---------------------------------------------------------------------------
  void _showCloneSectionModal() {
    if (_cloneableSections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other sections with existing routines found to clone.')),
      );
      return;
    }

    int? sourceClassId = _cloneableSections.first['class_id'] as int?;
    int? sourceSectionId = _cloneableSections.first['section_id'] as int?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.copy_all_rounded, color: AppTheme.emerald, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'Clone Section Timetable',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.dark,
                            ),
                          ),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(modalCtx)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Copy the entire weekly timetable from an existing section into this one in 1 tap.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 18),

                  Text('Source Section', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.lightBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: '$sourceClassId-$sourceSectionId',
                        isExpanded: true,
                        items: _cloneableSections.map<DropdownMenuItem<String>>((cs) {
                          final cId = cs['class_id'];
                          final sId = cs['section_id'];
                          return DropdownMenuItem<String>(
                            value: '$cId-$sId',
                            child: Text(cs['label'] ?? 'Section', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final parts = val.split('-');
                            setModalState(() {
                              sourceClassId = int.parse(parts[0]);
                              sourceSectionId = int.parse(parts[1]);
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        if (sourceClassId == null || sourceSectionId == null) return;
                        Navigator.pop(modalCtx);
                        setState(() => _isLoading = true);

                        final res = await _api.cloneSectionRoutine(
                          sourceClassId: sourceClassId!,
                          sourceSectionId: sourceSectionId!,
                          targetClassId: _selectedClassId!,
                          targetSectionId: _selectedSectionId!,
                        );

                        setState(() => _isLoading = false);

                        if (res.success) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: AppTheme.emerald,
                              ),
                            );
                          }
                          _fetchRoutines();
                        } else {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: AppTheme.crimson,
                              ),
                            );
                          }
                        }
                      },
                      child: Text(
                        'Clone Timetable Now',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 9. Confirm Delete Slot
  // ---------------------------------------------------------------------------
  void _confirmDeleteSlot(int slotId, String subjectName) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Remove Routine Slot?',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: Text(
            'Are you sure you want to remove the "$subjectName" period slot from this timetable?',
            style: const TextStyle(fontSize: 13, color: AppTheme.dark),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.crimson,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                setState(() => _isLoading = true);
                final res = await _api.deleteRoutine(slotId);
                setState(() => _isLoading = false);

                if (res.success) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(res.message), backgroundColor: AppTheme.emerald),
                    );
                  }
                  _fetchRoutines();
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(res.message), backgroundColor: AppTheme.crimson),
                    );
                  }
                }
              },
              child: const Text('Delete Slot', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
