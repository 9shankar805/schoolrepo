import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../widgets/common_widgets.dart';
import '../providers/teacher_provider.dart';
import '../providers/auth_provider.dart';
import 'students_screen.dart';
import 'attendance_screen.dart';
import 'assignments_screen.dart';
import 'marks_entry_screen.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedDayIndex = 1; // Monday default (0=Sun, 1=Mon)
  String _searchQuery = '';
  String _selectedFilter = 'All';
  bool _isSearchVisible = false;
  final TextEditingController _searchController = TextEditingController();
  final ApiService _apiService = ApiService();
  Map<String, List<Map<String, dynamic>>> _weeklyRoutine = {};
  List<Map<String, dynamic>> _periodRequests = [];
  List<Map<String, dynamic>> _periodOptions = [];
  bool _loadingRoutine = true;

  final List<String> _routineDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  final List<String> _routineDayNames = [
    'Sunday (आइतबार)',
    'Monday (सोमबार)',
    'Tuesday (मंगलबार)',
    'Wednesday (बुधबार)',
    'Thursday (बिहीबार)',
    'Friday (शुक्रबार)',
    'Saturday (शनिबार)',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadScheduleAndRequests();
  }

  Future<void> _loadScheduleAndRequests() async {
    setState(() => _loadingRoutine = true);
    final results = await Future.wait([
      _apiService.getWeeklySchedule(),
      _apiService.getPeriodRequests(),
      _apiService.getPeriodOptions(),
    ]);
    if (!mounted) return;

    final schedRes = results[0];
    final reqRes = results[1];
    final optRes = results[2];

    setState(() {
      _loadingRoutine = false;
      if (schedRes.success && schedRes.data != null) {
        final rawSched = schedRes.data!['schedule'];
        if (rawSched is Map) {
          final parsed = <String, List<Map<String, dynamic>>>{};
          rawSched.forEach((k, v) {
            if (v is List) {
              parsed[k.toString().toLowerCase()] = v
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            }
          });
          _weeklyRoutine = parsed;
        }
      }
      if (reqRes.success && reqRes.data != null) {
        final rawReqs = reqRes.data!['requests'];
        if (rawReqs is List) {
          _periodRequests = rawReqs
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      if (optRes.success && optRes.data != null) {
        final rawOpts = optRes.data!['classes'];
        if (rawOpts is List) {
          _periodOptions = rawOpts
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teacher = Provider.of<TeacherProvider>(context);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final incharge = auth.classInchargeInfo;
    final List<TeacherClass> classList = teacher.teacherClasses.where((c) =>
      !c.section.contains('Mt. Everest') &&
      !c.section.contains('Annapurna') &&
      !c.section.contains('Science A') &&
      !c.section.contains('Mgmt A')
    ).toList();

    // If teacherClasses doesn't have incharge yet, ensure it is added
    if (incharge != null) {
      final cName = incharge['class_name']?.toString() ?? incharge['name']?.toString();
      final sName = incharge['section_name']?.toString() ?? incharge['section']?.toString();
      if (cName != null && cName.isNotEmpty) {
        final secStr = sName != null && sName.isNotEmpty ? '$cName — $sName' : cName;
        final hasIncharge = classList.any((c) =>
          c.section.trim().toLowerCase() == secStr.trim().toLowerCase() ||
          c.isClassTeacher
        );
        if (!hasIncharge) {
          classList.insert(0, TeacherClass(
            id: 0,
            name: 'Class In-Charge (कक्षा शिक्षक)',
            section: secStr,
            room: 'Room 101',
            time: '10:00 AM - 04:00 PM',
            subject: 'Class Teacher',
            students: teacher.studentsCount > 0 ? teacher.studentsCount : 0,
            isClassTeacher: true,
            classId: incharge['class_id'] is int ? incharge['class_id'] : int.tryParse(incharge['class_id']?.toString() ?? ''),
            sectionId: incharge['section_id'] is int ? incharge['section_id'] : int.tryParse(incharge['section_id']?.toString() ?? ''),
          ));
        }
      }
    }

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar with Academic Badge & Controls matching reference
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppTheme.primary.withValues(alpha: 0.2),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: Image.asset(
                                        'assets/icons/3d/crown.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(
                                          Icons.school_rounded,
                                          size: 11,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'ACADEMIC SESSION 2081 B.S.',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? const Color(0xFF60A5FA) : AppTheme.primary,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'My classes',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Image.asset(
                                    'assets/images/illustrations/teacher_header.png',
                                    width: 36,
                                    height: 36,
                                    fit: BoxFit.contain,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleIconButton(
                              icon: _isSearchVisible ? Icons.close_rounded : Icons.search_rounded,
                              size: 40,
                              onTap: () {
                                setState(() {
                                  _isSearchVisible = !_isSearchVisible;
                                  if (!_isSearchVisible) {
                                    _searchQuery = '';
                                    _searchController.clear();
                                  }
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _showClassesMenuSheet(context, isDark),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E293B),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF1E293B).withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.menu_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Expandable Animated Search Bar
                    if (_isSearchVisible) ...[
                      const SizedBox(height: 12),
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppTheme.darkCardBorder : const Color(0xFFCBD5E1),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, size: 20, color: AppTheme.darkSubtext),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                autofocus: true,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : AppTheme.dark,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Search subject, section, or room...',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.darkSubtext,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                onChanged: (val) {
                                  setState(() => _searchQuery = val);
                                },
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                child: const Icon(Icons.cancel_rounded, size: 18, color: AppTheme.darkSubtext),
                              ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 150.ms).slideY(begin: -0.1),
                    ],

                    const SizedBox(height: 14),

                    // Professional Segmented Tab Switcher (No text truncation!)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? AppTheme.darkCardBorder : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        tabAlignment: TabAlignment.fill,
                        labelPadding: EdgeInsets.zero,
                        indicator: BoxDecoration(
                          color: isDark ? const Color(0xFF2563EB) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        labelColor: isDark ? Colors.white : AppTheme.primary,
                        unselectedLabelColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        tabs: [
                          Tab(
                            height: 38,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: Image.asset(
                                        'assets/icons/3d/my_classes.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.school_outlined, size: 14),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Text('Assigned Classes'),
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: (isDark ? Colors.white : AppTheme.primary).withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${classList.length}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          color: isDark ? Colors.white : AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Tab(
                            height: 38,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: Image.asset(
                                        'assets/icons/3d/calendar.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.calendar_month_rounded, size: 14),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Text('Weekly Routine'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildClassesListTab(isDark, classList),
              _buildWeeklyRoutineTab(isDark, classList),
            ],
          ),
        ),
      ),
    );
  }

  // --- TAB 1: Assigned Classes List ---
  Widget _buildClassesListTab(bool isDark, List<TeacherClass> classList) {
    final filtered = classList.where((c) {
      final matchesSearch = _searchQuery.isEmpty ||
          c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.section.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.room.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'Ongoing') {
        return c.isOngoing;
      }
      return true;
    }).toList();

    final teacher = Provider.of<TeacherProvider>(context);
    final totalStudents = teacher.studentsCount;
    final ongoingCount = classList.where((c) => c.isOngoing).length;

    // Calculate unique sections
    final uniqueSections = classList.map((c) => c.section).toSet().length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Quick Stats Summary Row with 3D Icons
          Row(
            children: [
              _buildSummaryCard(
                label: 'Active Classes',
                value: '${classList.length}',
                subLabel: '$uniqueSections Sections',
                imageAsset: 'assets/icons/3d/my_classes.png',
                fallbackIcon: Icons.menu_book_rounded,
                color: const Color(0xFF2563EB), // Royal Blue
                bgLight: const Color(0xFFEFF6FF),
                isDark: isDark,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                label: 'Total Students',
                value: '$totalStudents',
                subLabel: 'Enrolled Roster',
                imageAsset: 'assets/icons/3d/student-3d-icon-png-download-3369778.webp',
                fallbackIcon: Icons.groups_rounded,
                color: const Color(0xFF059669), // Emerald Green
                bgLight: const Color(0xFFECFDF5),
                isDark: isDark,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                label: 'Period Requests',
                value: '${_periodRequests.length}',
                subLabel: '${_periodRequests.where((r) => (r['status'] ?? '') == 'pending').length} Pending',
                imageAsset: 'assets/icons/3d/calendar.png',
                fallbackIcon: Icons.schedule_rounded,
                color: const Color(0xFF7C3AED), // Rich Violet
                bgLight: const Color(0xFFF5F3FF),
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Filter Chips Strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', 'All (${classList.length})', isDark),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'Ongoing',
                  ongoingCount > 0 ? 'Live Now ($ongoingCount)' : 'Live Classes (0)',
                  isDark,
                  icon: Icons.circle,
                  iconColor: const Color(0xFF10B981),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Apply / Sign Period & Class Action Bar
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.assignment_add, color: AppTheme.primary, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Apply / Sign for a Period', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      Text('Request a class period or subject assignment for Admin approval', style: TextStyle(fontSize: 11, color: AppTheme.grey)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _showApplyPeriodSheet(context),
                  child: const Text('Apply', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),

          if (_periodRequests.isNotEmpty) ...[
            const Text('My Period & Class Requests', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ..._periodRequests.take(5).map((pr) {
              final st = (pr['status'] ?? 'pending').toString().toLowerCase();
              final stColor = st == 'approved' ? AppTheme.green : (st == 'rejected' ? AppTheme.red : AppTheme.orange);
              final clsName = pr['class_name']?.toString() ?? 'Class';
              final secName = pr['section_name']?.toString() ?? '';
              final crsName = pr['course_name']?.toString() ?? '';
              final dayName = pr['weekday_name']?.toString() ?? '';
              final startStr = pr['start']?.toString() ?? '';
              final endStr = pr['end']?.toString() ?? '';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: stColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$clsName${secName.isNotEmpty ? ' — $secName' : ''}${crsName.isNotEmpty ? ' ($crsName)' : ''}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dayName.isNotEmpty && startStr.isNotEmpty
                                ? '$dayName • $startStr – $endStr'
                                : 'Class Assignment Request',
                            style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: stColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        st.toUpperCase(),
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: stColor),
                      ),
                    ),
                    if (st == 'pending' && pr['id'] is int) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () async {
                          final res = await _apiService.cancelPeriodRequest(pr['id'] as int);
                          if (res.success) _loadScheduleAndRequests();
                        },
                        child: const Icon(Icons.close_rounded, size: 18, color: AppTheme.red),
                      ),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
          ],

          // Section Header with Dynamic Count
          SectionHeader(
            title: 'Assigned Subject Sections',
            subtitle: 'Curriculum coverage, student roster & marks',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.15),
                  width: 0.8,
                ),
              ),
              child: Text(
                '${filtered.length} ${filtered.length == 1 ? 'Subject' : 'Subjects'}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Class Cards List or Empty State
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              alignment: Alignment.center,
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 48,
                    color: isDark ? Colors.white38 : Colors.black26,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No classes match your search',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white70 : AppTheme.darkSubtext,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filtered.asMap().entries.map((e) {
              final idx = e.key;
              final cls = e.value;
              return _buildVedaClassCard(cls, idx, isDark)
                  .animate()
                  .fadeIn(delay: (idx * 60).ms)
                  .slideY(begin: 0.05);
            }),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String filterKey,
    String label,
    bool isDark, {
    IconData? icon,
    Color? iconColor,
  }) {
    final isSelected = _selectedFilter == filterKey;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = filterKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary
              : (isDark ? AppTheme.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.primary
                : (isDark ? AppTheme.darkCardBorder : const Color(0xFFCBD5E1)),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 8, color: isSelected ? Colors.white : iconColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : const Color(0xFF475569)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required String subLabel,
    required String imageAsset,
    required IconData fallbackIcon,
    required Color color,
    required Color bgLight,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppTheme.darkCardBorder : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.25 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isDark ? color.withValues(alpha: 0.18) : bgLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(fallbackIcon, color: color, size: 16),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : AppTheme.dark,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 1),
            Text(
              subLabel,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: AppTheme.darkSubtext,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // --- Dynamic Subject 3D Asset Matcher ---
  String _getSubject3DAsset(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('nepali') || lower.contains('नेपाली') || lower.contains('english') || lower.contains('grammar') || lower.contains('language')) {
      return 'assets/icons/3d/fluent_books.png';
    }
    if (lower.contains('math') || lower.contains('opt.') || lower.contains('calculus') || lower.contains('compulsory')) {
      return 'assets/icons/3d/puzzle.png';
    }
    if (lower.contains('sci') || lower.contains('physics') || lower.contains('chem') || lower.contains('bio')) {
      return 'assets/icons/3d/bulb.png';
    }
    if (lower.contains('social') || lower.contains('history') || lower.contains('geography')) {
      return 'assets/icons/3d/map_pin.png';
    }
    if (lower.contains('computer') || lower.contains('coding') || lower.contains('ict')) {
      return 'assets/icons/3d/nav_computer.png';
    }
    return 'assets/icons/3d/fluent_books.png';
  }

  // --- Dynamic Subject Icon Matcher ---
  IconData _getSubjectIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('nepali') || lower.contains('नेपाली')) return Icons.menu_book_rounded;
    if (lower.contains('english') || lower.contains('grammar')) return Icons.spellcheck_rounded;
    if (lower.contains('math') || lower.contains('opt.') || lower.contains('calculus') || lower.contains('compulsory')) {
      return Icons.calculate_rounded;
    }
    if (lower.contains('sci') || lower.contains('physics') || lower.contains('chem') || lower.contains('bio')) {
      return Icons.science_rounded;
    }
    if (lower.contains('social') || lower.contains('history') || lower.contains('geography')) return Icons.public_rounded;
    if (lower.contains('computer') || lower.contains('coding') || lower.contains('ict')) return Icons.terminal_rounded;
    if (lower.contains('health') || lower.contains('physical') || lower.contains('sports')) return Icons.sports_soccer_rounded;
    if (lower.contains('art') || lower.contains('draw') || lower.contains('music')) return Icons.palette_rounded;
    return Icons.auto_stories_rounded;
  }

  // --- Dynamic Subject Accent Color Matcher ---
  Color _getSubjectColor(String name, int index) {
    final lower = name.toLowerCase();
    if (lower.contains('nepali') || lower.contains('नेपाली')) return const Color(0xFF6366F1); // Indigo
    if (lower.contains('english')) return const Color(0xFF0284C7); // Sky Blue
    if (lower.contains('math')) return const Color(0xFF2563EB); // Royal Blue
    if (lower.contains('sci')) return const Color(0xFF0D9488); // Teal
    if (lower.contains('social')) return const Color(0xFFD97706); // Amber
    if (lower.contains('computer')) return const Color(0xFF7C3AED); // Purple

    const palette = [
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
      Color(0xFF0D9488),
      Color(0xFFD97706),
      Color(0xFFE11D48),
    ];
    return palette[index % palette.length];
  }

  Widget _buildVedaClassCard(TeacherClass cls, int index, bool isDark) {
    final color = _getSubjectColor(cls.name, index);
    final isOngoing = cls.isOngoing;
    final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);
    final realStudentCount = cls.students > 0
        ? cls.students
        : teacherProvider.studentList.where((s) {
            if (cls.classId != null && s.classId != null && s.classId != cls.classId) return false;
            if (cls.sectionId != null && s.sectionId != null && s.sectionId != cls.sectionId) return false;
            return cls.classId != null || cls.sectionId != null;
          }).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isOngoing
              ? (isDark ? const Color(0xFF3B82F6) : AppTheme.primary)
              : (isDark ? AppTheme.darkCardBorder : const Color(0xFFE2E8F0)),
          width: isOngoing ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.18 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ClassDetailScreen(cls: cls)),
          ),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Subject Icon + Title + Real Student Count
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset(
                        _getSubject3DAsset(cls.name),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(_getSubjectIcon(cls.name), size: 22, color: color),
                      ),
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
                                  cls.name,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isOngoing) ...[
                                const SizedBox(width: 6),
                                _buildLiveBeaconBadge(),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  cls.section,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (cls.isClassTeacher) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: const Text(
                                    'Class Teacher',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFD97706),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '$realStudentCount',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.white : AppTheme.dark,
                            ),
                          ),
                          const Text(
                            'students',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.darkSubtext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (cls.time.trim().isNotEmpty || cls.room.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (cls.time.trim().isNotEmpty)
                        _buildPillChip(Icons.access_time_rounded, cls.time, isDark),
                      if (cls.room.trim().isNotEmpty)
                        _buildPillChip(Icons.location_on_outlined, cls.room, isDark),
                    ],
                  ),
                ],
                const SizedBox(height: 12),

                // Divider line
                Divider(
                  height: 1,
                  color: isDark ? AppTheme.darkCardBorder : const Color(0xFFF1F5F9),
                ),
                const SizedBox(height: 10),

                // Quick Action Pill Buttons
                Row(
                  children: [
                    Expanded(
                      child: _buildClassQuickBtn(
                        imageAsset: 'assets/icons/3d/fluent_clipboard.png',
                        fallbackIcon: Icons.fact_check_rounded,
                        label: 'Haziri',
                        color: const Color(0xFF059669),
                        bgColor: const Color(0xFFECFDF5),
                        isDark: isDark,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildClassQuickBtn(
                        imageAsset: 'assets/icons/3d/student-3d-icon-png-download-3369778.webp',
                        fallbackIcon: Icons.groups_rounded,
                        label: 'Students',
                        color: const Color(0xFF2563EB),
                        bgColor: const Color(0xFFEFF6FF),
                        isDark: isDark,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StudentsScreen(filterClass: cls.section),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildClassQuickBtn(
                        imageAsset: 'assets/icons/3d/homework.png',
                        fallbackIcon: Icons.assignment_rounded,
                        label: 'Homework',
                        color: const Color(0xFFD97706),
                        bgColor: const Color(0xFFFFFBEB),
                        isDark: isDark,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildClassQuickBtn(
                        imageAsset: 'assets/icons/3d/medal.png',
                        fallbackIcon: Icons.edit_note_rounded,
                        label: 'Marks',
                        color: const Color(0xFF7C3AED),
                        bgColor: const Color(0xFFF5F3FF),
                        isDark: isDark,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MarksEntryScreen(
                              initialClass: cls.section,
                              initialSubject: cls.subject,
                            ),
                          ),
                        ),
                      ),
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

  // --- Pulsing Live Beacon Badge ---
  Widget _buildLiveBeaconBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1.3, 1.3),
                duration: 900.ms,
              ),
          const SizedBox(width: 4),
          const Text(
            'LIVE NOW',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: Color(0xFF059669),
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillChip(IconData icon, String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.darkSubtext),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.darkSubtext,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassQuickBtn({
    required String imageAsset,
    required IconData fallbackIcon,
    required String label,
    required Color color,
    required Color bgColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 1),
          decoration: BoxDecoration(
            color: isDark ? color.withValues(alpha: 0.14) : bgColor,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: color.withValues(alpha: isDark ? 0.3 : 0.2),
              width: 0.8,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: Image.asset(
                        imageAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(fallbackIcon, size: 12.5, color: color),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- TAB 2: Weekly Routine Timetable (Real Backend Schedule) ---
  Widget _buildWeeklyRoutineTab(bool isDark, [List<TeacherClass>? classList]) {
    const dayKeys = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];
    final selectedKey = dayKeys[_selectedDayIndex.clamp(0, dayKeys.length - 1)];
    final rawSlots = _weeklyRoutine[selectedKey] ?? [];
    final palette = [
      (const Color(0xFFE0F2FE), const Color(0xFFBAE6FD), const Color(0xFF0284C7)),
      (const Color(0xFFFCE7F3), const Color(0xFFFBCFE8), const Color(0xFFDB2777)),
      (const Color(0xFFFEF3C7), const Color(0xFFFDE68A), const Color(0xFFD97706)),
      (const Color(0xFFDCFCE7), const Color(0xFFBBF7D0), const Color(0xFF16A34A)),
    ];

    final routineItems = rawSlots.asMap().entries.map((entry) {
      final idx = entry.key;
      final slot = entry.value;
      final colors = palette[idx % palette.length];
      final room = slot['room']?.toString() ?? '';
      return <String, dynamic>{
        'time': slot['start_time']?.toString() ?? slot['time']?.toString() ?? '',
        'class': slot['section']?.toString() ?? slot['class_name']?.toString() ?? 'Class',
        'period': 'Period ${slot['period_number'] ?? (idx + 1)}',
        'subject': slot['subject']?.toString() ?? 'Subject',
        'chapter': '${slot['time'] ?? ''}${room.isNotEmpty ? ' • $room' : ''}',
        'progress': 1.0,
        'progressLabel': slot['is_live'] == true ? 'LIVE' : 'Approved',
        'totalChapters': 1,
        'completedChapters': 1,
        'color': colors.$1,
        'borderColor': colors.$2,
        'accentColor': colors.$3,
        'iconAsset': 'assets/icons/3d/book.png',
        'isFree': false,
      };
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadScheduleAndRequests,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Horizontal Day Selector Pills (Mon - Sat)
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _routineDays.length,
                itemBuilder: (context, idx) {
                  final isSelected = idx == _selectedDayIndex;
                  final dayCode = _routineDays[idx];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDayIndex = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 54,
                      height: 50,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF1E293B)
                            : (isDark ? AppTheme.darkCard : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF1E293B)
                              : (isDark ? AppTheme.darkCardBorder : const Color(0xFFE2E8F0)),
                          width: isSelected ? 1.4 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          dayCode,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : const Color(0xFF475569)),
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Day header strip
            Row(
              children: [
                Text(
                  _routineDayNames[_selectedDayIndex],
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${routineItems.length} ${routineItems.length == 1 ? 'Period' : 'Periods'}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isDark ? const Color(0xFF60A5FA) : AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showApplyPeriodSheet(context, initialWeekday: _selectedDayIndex + 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '+ Apply Period',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_loadingRoutine)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (routineItems.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: isDark ? AppTheme.darkCardBorder : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.event_available_rounded, size: 40, color: AppTheme.grey),
                    const SizedBox(height: 10),
                    const Text(
                      'No periods assigned for this day yet.',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Apply or sign for a period below and wait for Admin approval.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: AppTheme.grey),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _showApplyPeriodSheet(context, initialWeekday: _selectedDayIndex + 1),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Apply / Sign Period', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              )
            else
              ...List.generate(routineItems.length, (idx) {
                final item = routineItems[idx];
                return _buildRoutineTimelineRow(item, isDark);
              }),
          ],
        ),
      ),
    );
  }

  void _showClassesMenuSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppTheme.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Classes & Routine Menu',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.primary),
                title: const Text('Apply / Sign for a Period', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showApplyPeriodSheet(context, initialWeekday: _selectedDayIndex + 1);
                },
              ),
              ListTile(
                leading: const Icon(Icons.sync_rounded, color: AppTheme.green),
                title: const Text('Refresh Classes & Routine', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _loadScheduleAndRequests();
                  Provider.of<TeacherProvider>(context, listen: false).refreshAll();
                },
              ),
              ListTile(
                leading: const Icon(Icons.fact_check_outlined, color: AppTheme.orange),
                title: const Text('Take Attendance (Haziri)', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_outlined, color: AppTheme.blue),
                title: const Text('Student Roster', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentsScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: AppTheme.purple),
                title: const Text('Marks Entry', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MarksEntryScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showApplyPeriodSheet(BuildContext context, {int initialWeekday = 1}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String requestType = 'period_claim';
    int? selectedClassId = _periodOptions.isNotEmpty ? _periodOptions.first['id'] as int? : null;
    int? selectedSectionId;
    int? selectedCourseId;
    int weekday = initialWeekday;
    final startCtrl = TextEditingController(text: '09:30');
    final endCtrl = TextEditingController(text: '10:15');
    final roomCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    bool submitting = false;

    void syncDependent(StateSetter setModalState) {
      final cls = _periodOptions.where((c) => c['id'] == selectedClassId).toList();
      if (cls.isNotEmpty) {
        final secs = (cls.first['sections'] as List?) ?? [];
        final crss = (cls.first['courses'] as List?) ?? [];
        selectedSectionId = secs.isNotEmpty ? secs.first['id'] as int? : null;
        selectedCourseId = crss.isNotEmpty ? crss.first['id'] as int? : null;
      } else {
        selectedSectionId = null;
        selectedCourseId = null;
      }
      setModalState(() {});
    }

    if (selectedClassId != null) {
      final cls = _periodOptions.where((c) => c['id'] == selectedClassId).toList();
      if (cls.isNotEmpty) {
        final secs = (cls.first['sections'] as List?) ?? [];
        final crss = (cls.first['courses'] as List?) ?? [];
        selectedSectionId = secs.isNotEmpty ? secs.first['id'] as int? : null;
        selectedCourseId = crss.isNotEmpty ? crss.first['id'] as int? : null;
      }
    }

    const dayLabels = {1: 'Sun', 2: 'Mon', 3: 'Tue', 4: 'Wed', 5: 'Thu', 6: 'Fri'};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final currentCls = _periodOptions.where((c) => c['id'] == selectedClassId).toList();
          final sections = currentCls.isNotEmpty ? ((currentCls.first['sections'] as List?) ?? []) : [];
          final courses = currentCls.isNotEmpty ? ((currentCls.first['courses'] as List?) ?? []) : [];

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(modalCtx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Apply / Sign Period', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Period Claim'),
                        selected: requestType == 'period_claim',
                        onSelected: (_) => setModalState(() => requestType = 'period_claim'),
                      ),
                      ChoiceChip(
                        label: const Text('Class Assignment'),
                        selected: requestType == 'class_assignment',
                        onSelected: (_) => setModalState(() => requestType = 'class_assignment'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_periodOptions.isEmpty)
                    const Text('No classes available.', style: TextStyle(color: AppTheme.grey))
                  else ...[
                    DropdownButtonFormField<int>(
                      value: selectedClassId,
                      decoration: const InputDecoration(labelText: 'Class *'),
                      items: _periodOptions
                          .map((c) => DropdownMenuItem<int>(
                                value: c['id'] as int,
                                child: Text(c['name']?.toString() ?? 'Class'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        selectedClassId = v;
                        syncDependent(setModalState);
                      },
                    ),
                    const SizedBox(height: 10),
                    if (sections.isNotEmpty)
                      DropdownButtonFormField<int>(
                        value: selectedSectionId,
                        decoration: const InputDecoration(labelText: 'Section'),
                        items: sections
                            .map((s) => DropdownMenuItem<int>(
                                  value: s['id'] as int,
                                  child: Text(s['name']?.toString() ?? 'Section'),
                                ))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedSectionId = v),
                      ),
                    const SizedBox(height: 10),
                    if (courses.isNotEmpty)
                      DropdownButtonFormField<int>(
                        value: selectedCourseId,
                        decoration: const InputDecoration(labelText: 'Subject / Course'),
                        items: courses
                            .map((co) => DropdownMenuItem<int>(
                                  value: co['id'] as int,
                                  child: Text(co['name']?.toString() ?? 'Subject'),
                                ))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedCourseId = v),
                      ),
                  ],
                  if (requestType == 'period_claim') ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      children: dayLabels.entries.map((e) => ChoiceChip(
                        label: Text(e.value),
                        selected: weekday == e.key,
                        onSelected: (_) => setModalState(() => weekday = e.key),
                      )).toList(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: startCtrl,
                            decoration: const InputDecoration(labelText: 'Start (HH:MM)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: endCtrl,
                            decoration: const InputDecoration(labelText: 'End (HH:MM)'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: roomCtrl,
                    decoration: const InputDecoration(labelText: 'Room (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes / Reason (optional)'),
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
                      onPressed: submitting || selectedClassId == null
                          ? null
                          : () async {
                              setModalState(() => submitting = true);
                              final res = await _apiService.applyForPeriod({
                                'class_id': selectedClassId,
                                if (selectedSectionId != null) 'section_id': selectedSectionId,
                                if (selectedCourseId != null) 'course_id': selectedCourseId,
                                'request_type': requestType,
                                if (requestType == 'period_claim') ...{
                                  'weekday': weekday,
                                  'start': startCtrl.text.trim(),
                                  'end': endCtrl.text.trim(),
                                },
                                if (roomCtrl.text.trim().isNotEmpty) 'room': roomCtrl.text.trim(),
                                if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                              });
                              if (!modalCtx.mounted) return;
                              Navigator.pop(modalCtx);
                              if (res.success) {
                                _loadScheduleAndRequests();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.green,
                                    content: Text('Period request sent to Admin for approval!'),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppTheme.red,
                                    content: Text(res.message.isNotEmpty ? res.message : 'Failed to submit request.'),
                                  ),
                                );
                              }
                            },
                      child: Text(submitting ? 'Submitting...' : 'Submit for Admin Approval', style: const TextStyle(fontWeight: FontWeight.w800)),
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

  List<Map<String, dynamic>> _getRoutineForDay(int dayIdx, [List<TeacherClass>? classList]) {
    final c1 = (classList != null && classList.isNotEmpty) ? classList[0].section : 'Class 1 — A';
    final s1 = (classList != null && classList.isNotEmpty) ? classList[0].name : 'Nepali';
    final c2 = (classList != null && classList.length > 1) ? classList[1].section : (classList != null && classList.isNotEmpty ? classList[0].section : 'Class 2 — A');
    final s2 = (classList != null && classList.length > 1) ? classList[1].name : (classList != null && classList.isNotEmpty ? classList[0].name : 'English');

    if (dayIdx == 0) {
      // Sunday / Day 0
      return [
        {
          'time': '09.00 AM',
          'class': c1,
          'period': 'Period 1',
          'isFree': false,
          'subject': s1,
          'iconAsset': 'assets/icons/3d/homework.png',
          'color': const Color(0xFFE0F2FE),
          'borderColor': const Color(0xFFBAE6FD),
          'accentColor': const Color(0xFF0284C7),
          'progress': 0.85,
          'progressLabel': '85%',
          'chapter': 'Ch1-Grammar & Vocabulary',
          'totalChapters': 12,
          'completedChapters': 8,
        },
        {
          'time': '10.00 AM',
          'class': c2,
          'period': 'Period 2',
          'isFree': true,
          'freeTitle': 'FREE PERIOD',
          'freeSub': 'Teacher prep & break hour',
          'illustration': 'assets/images/illustrations/free_period.png',
        },
        {
          'time': '11.00 AM',
          'class': c1,
          'period': 'Period 3',
          'isFree': false,
          'subject': s1,
          'iconAsset': 'assets/icons/3d/chat_text.png',
          'color': const Color(0xFFFFE4E6),
          'borderColor': const Color(0xFFFECDD3),
          'accentColor': const Color(0xFFE11D48),
          'progress': 0.50,
          'progressLabel': '50%',
          'chapter': 'Ch5-Reading & Literature',
          'totalChapters': 12,
          'completedChapters': 6,
        },
        {
          'time': '12.00 PM',
          'class': c2,
          'period': 'Period 4',
          'isFree': false,
          'subject': s2,
          'iconAsset': 'assets/icons/3d/map_pin.png',
          'color': const Color(0xFFFEF3C7),
          'borderColor': const Color(0xFFFDE68A),
          'accentColor': const Color(0xFFD97706),
          'progress': 0.75,
          'progressLabel': '75%',
          'chapter': 'Ch7-Our Environment & Society',
          'totalChapters': 12,
          'completedChapters': 9,
        },
        {
          'time': '02.00 PM',
          'class': c1,
          'period': 'Period 5',
          'isFree': false,
          'subject': s1,
          'iconAsset': 'assets/icons/3d/target.png',
          'color': const Color(0xFFD1FAE5),
          'borderColor': const Color(0xFFA7F3D0),
          'accentColor': const Color(0xFF059669),
          'progress': 0.92,
          'progressLabel': '92%',
          'chapter': 'Ch10-Exercise & Revision',
          'totalChapters': 12,
          'completedChapters': 11,
        },
      ];
    } else {
      // Other days
      final dayName = _routineDays[dayIdx];
      return [
        {
          'time': '09.00 AM',
          'class': c1,
          'period': 'Period 1',
          'isFree': false,
          'subject': s1,
          'iconAsset': 'assets/icons/3d/rocket.png',
          'color': const Color(0xFFE0F2FE),
          'borderColor': const Color(0xFFBAE6FD),
          'accentColor': const Color(0xFF0284C7),
          'progress': 0.70,
          'progressLabel': '70%',
          'chapter': 'Ch6-Language & Communication',
          'totalChapters': 14,
          'completedChapters': 10,
        },
        {
          'time': '10.00 AM',
          'class': c2,
          'period': 'Period 2',
          'isFree': false,
          'subject': s2,
          'iconAsset': 'assets/icons/3d/target.png',
          'color': const Color(0xFFD1FAE5),
          'borderColor': const Color(0xFFA7F3D0),
          'accentColor': const Color(0xFF059669),
          'progress': 0.80,
          'progressLabel': '80%',
          'chapter': 'Ch8-Expressions & Poems',
          'totalChapters': 15,
          'completedChapters': 12,
        },
        {
          'time': '11.00 AM',
          'class': 'Staff Room',
          'period': 'Break',
          'isFree': true,
          'freeTitle': 'FREE PERIOD',
          'freeSub': '$dayName Mentorship & Lesson Planning',
          'illustration': 'assets/images/illustrations/free_period.png',
        },
        {
          'time': '12.00 PM',
          'class': '10th B',
          'period': 'Period 4',
          'isFree': false,
          'subject': 'Nepali Sahitya',
          'iconAsset': 'assets/icons/3d/chat_bubble.png',
          'color': const Color(0xFFFFE4E6),
          'borderColor': const Color(0xFFFECDD3),
          'accentColor': const Color(0xFFE11D48),
          'progress': 0.88,
          'progressLabel': '88%',
          'chapter': 'Ch11-Hamro Samaj ra Sanskriti',
          'totalChapters': 12,
          'completedChapters': 10,
        },
      ];
    }
  }

  Widget _buildRoutineTimelineRow(Map<String, dynamic> item, bool isDark) {
    final isFree = item['isFree'] == true;
    final time = item['time'] as String;
    final className = item['class'] as String;
    final period = item['period'] as String;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Column: Time & Class Period
          SizedBox(
            width: 76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  className,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  period,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.darkSubtext,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right Column: Card
          Expanded(
            child: isFree
                ? _buildFreePeriodCard(item, isDark)
                : _buildPastelSubjectCard(item, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildFreePeriodCard(Map<String, dynamic> item, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppTheme.darkCardBorder : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item['freeTitle'] ?? 'FREE PERIOD',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item['freeSub'] ?? 'Teacher prep & break hour',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.darkSubtext,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Image.asset(
            item['illustration'] ?? 'assets/images/illustrations/free_period.png',
            height: 52,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.coffee_rounded,
              color: Color(0xFFD97706),
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastelSubjectCard(Map<String, dynamic> item, bool isDark) {
    final Color cardColor = item['color'] as Color;
    final Color borderColor = item['borderColor'] as Color;
    final Color accentColor = item['accentColor'] as Color;
    final double progress = (item['progress'] as num).toDouble();
    final String subject = item['subject'] as String;
    final String chapter = item['chapter'] as String;
    final String progressLabel = item['progressLabel'] as String;
    final int totalChapters = item['totalChapters'] as int;
    final int completedChapters = item['completedChapters'] as int;
    final String iconAsset = item['iconAsset'] as String;

    final bg = isDark
        ? Color.alphaBlend(cardColor.withValues(alpha: 0.16), const Color(0xFF1E293B))
        : cardColor;
    final border = isDark ? cardColor.withValues(alpha: 0.35) : borderColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.2)
                : cardColor.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Subject icon + name + progress %
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Image.asset(
                  iconAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.book_rounded,
                    size: 16,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  subject,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
              Text(
                progressLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),

          // Chapter Title
          Text(
            chapter,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white70 : const Color(0xFF475569),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 7),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4.5,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.65),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 6),

          // Footer Row: Total chapters & completed
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total chapters : $totalChapters',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
              Text(
                'Completed : $completedChapters',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- Class Detail Screen ---
class ClassDetailScreen extends StatelessWidget {
  final TeacherClass cls;
  const ClassDetailScreen({super.key, required this.cls});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teacher = Provider.of<TeacherProvider>(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        title: Text('${cls.name} (${cls.section})'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        child: Column(
          children: [
            // Header Gradient Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F4C81), Color(0xFF1E3A8A), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E3A8A).withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cls.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    cls.section,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildDetailStatChip(Icons.groups_rounded, '${cls.students}', 'Students'),
                      const SizedBox(width: 10),
                      _buildDetailStatChip(Icons.location_on_outlined, cls.room.split(' ')[0], 'Room'),
                      const SizedBox(width: 10),
                      _buildDetailStatChip(Icons.stars_rounded, cls.avgGrade.toStringAsFixed(1), 'Avg GPA'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Academic Actions
            const SectionHeader(title: 'Quick Academic Actions'),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.1,
              children: [
                _buildActionTile(
                  icon: Icons.fact_check_rounded,
                  label: 'Take Haziri',
                  color: AppTheme.green,
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                  ),
                ),
                _buildActionTile(
                  icon: Icons.edit_note_rounded,
                  label: 'Enter Marks',
                  color: AppTheme.blue,
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MarksEntryScreen(
                        initialClass: cls.section,
                        initialSubject: cls.subject,
                      ),
                    ),
                  ),
                ),
                _buildActionTile(
                  icon: Icons.assignment_rounded,
                  label: 'Grihakarya',
                  color: AppTheme.orange,
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
                  ),
                ),
                _buildActionTile(
                  icon: Icons.people_alt_rounded,
                  label: 'Student Roster',
                  color: AppTheme.purple,
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => StudentsScreen(filterClass: cls.section)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Top Students in this class
            SectionHeader(
              title: 'Student Roster (${cls.section})',
              actionLabel: 'View All',
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => StudentsScreen(filterClass: cls.section)),
              ),
            ),
            const SizedBox(height: 12),
            ...(() {
              final normTarget = cls.section.replaceAll('—', '-').replaceAll('–', '-').trim().toLowerCase();
              return teacher.studentList.where((s) {
                if (cls.classId != null && s.classId != null && s.classId != cls.classId) return false;
                if (cls.sectionId != null && s.sectionId != null && s.sectionId != cls.sectionId) return false;
                if (cls.classId == null || cls.sectionId == null) {
                  final normSec = s.displayClassSection.replaceAll('—', '-').replaceAll('–', '-').trim().toLowerCase();
                  if (normSec != normTarget) return false;
                }
                return true;
              }).take(5);
            })().map((s) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppTheme.darkCardBorder : AppTheme.cardBorder,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primary.withValues(alpha: 0.1),
                    ),
                    child: Center(
                      child: Text(
                        s.avatar,
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Roll No: ${s.rollNo} • GPA: ${s.gpa.toStringAsFixed(2)} • Haziri: ${(s.attendance * 100).toInt()}%',
                          style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext),
                        ),
                      ],
                    ),
                  ),
                  GradeBadge(grade: s.grade),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailStatChip(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppTheme.darkCardBorder : AppTheme.cardBorder,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppTheme.dark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
