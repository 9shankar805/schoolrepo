import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/approvals_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/glass_container.dart';
import '../widgets/metric_card.dart';
import '../widgets/common_widgets.dart';
import '../widgets/user_avatar.dart';
import 'broadcast_screen.dart';
import 'qr_scanner_screen.dart';
import 'login_screen.dart';
import 'academics_screen.dart';
import 'admin_profile_screen.dart';
import 'operations_hub_screen.dart';
import 'roles_permissions_screen.dart';
import 'coordinator_hub_screen.dart';
import 'hostel_manager_screen.dart';
import 'transport_manager_screen.dart';
import 'exam_controller_screen.dart';
import 'exam_hall_planning_screen.dart';
import 'librarian_screen.dart';
import 'approvals_screen.dart';
import 'discipline_pastoral_screen.dart';
import 'routine_maker_screen.dart';
import 'visitor_manager_screen.dart';
import 'teacher_management_screen.dart';
import 'student_attendance_screen.dart';
import 'notifications_screen.dart';
import 'academic_calendar_screen.dart';
import 'staff_hr_payroll_screen.dart';
import 'certificate_manager_screen.dart';
import 'school_settings_screen.dart';
import 'admissions_management_screen.dart';
import 'student_promotion_screen.dart';
import 'student_id_card_screen.dart';
import 'campus_infirmary_screen.dart';
import 'syllabus_homework_screen.dart';
import 'staff_leave_management_screen.dart';
import 'analytics_reports_screen.dart';
import 'crisis_sos_screen.dart';
import '../services/app_security_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context);
    final dash = Provider.of<DashboardProvider>(context);
    final approvals = Provider.of<ApprovalsProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);

    final kpis = dash.kpis ?? {};
    final finance = dash.finance ?? {};

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: () async {
            await Future.wait([
              dash.fetchDashboard(silent: true),
              approvals.fetchApprovals(),
            ]);
          },
          child: dash.isLoading && dash.data == null
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Modern Header Matching Parent App
                      _buildHeader(context, auth, dash, theme, isDark),
                      const SizedBox(height: 18),

                      // Executive Hero Gradient Card
                      _buildHeroCard(context, auth, dash, approvals, kpis, finance),
                      const SizedBox(height: 18),

                      // Urgent Approvals Banner
                      if (approvals.totalPending > 0) ...[
                        _buildApprovalsAlert(context, approvals, isDark),
                        const SizedBox(height: 18),
                      ],

                      // 4-Grid Key Metrics
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.25,
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const StudentAttendanceScreen()),
                              );
                            },
                            child: MetricCard(
                              title: 'Students Today',
                              value: '${kpis['student_att_rate'] ?? 0}%',
                              subtitle: '${kpis['students_present'] ?? 0} / ${kpis['total_students'] ?? 0}',
                              icon: Icons.school_rounded,
                              color: AppTheme.primary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TeacherManagementScreen()),
                              );
                            },
                            child: MetricCard(
                              title: 'Staff On Duty',
                              value: '${kpis['teachers_present'] ?? 0}',
                              subtitle: 'Total: ${kpis['total_teachers'] ?? 0}',
                              icon: Icons.badge_rounded,
                              color: AppTheme.green,
                            ),
                          ),
                          MetricCard(
                            title: 'Cash Collected Today',
                            value: 'NPR ${(finance['today_collection'] ?? 0).toInt()}',
                            subtitle: 'Today',
                            icon: Icons.payments_rounded,
                            color: AppTheme.orange,
                          ),
                          MetricCard(
                            title: 'Total Dues',
                            value: 'NPR ${(finance['total_dues_amount'] ?? 0).toInt()}',
                            subtitle: '${finance['total_unpaid_bills'] ?? 0} invoices',
                            icon: Icons.receipt_long_rounded,
                            color: AppTheme.red,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Quick Executive Actions
                      const SectionHeader(title: 'Executive Actions'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionButton(
                              icon: Icons.qr_code_scanner_rounded,
                              label: 'Gate Scanner',
                              color: AppTheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickActionButton(
                              icon: Icons.campaign_rounded,
                              label: 'Broadcast',
                              color: AppTheme.red,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const BroadcastScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickActionButton(
                              icon: Icons.auto_stories_rounded,
                              label: 'Academics',
                              color: AppTheme.green,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const AcademicsScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickActionButton(
                              icon: Icons.hub_rounded,
                              label: 'Operations',
                              color: AppTheme.secondary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const OperationsHubScreen()),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Specialized Command Hubs (Organized by Management Category Containers)
                      const SectionHeader(title: 'Command Hubs'),
                      const SizedBox(height: 12),

                      Builder(
                        builder: (context) {
                          final groups = <_HubCategory>[
                            _HubCategory(
                              title: 'Student & Academic Management',
                              icon: Icons.school_rounded,
                              color: AppTheme.royalBlue,
                              items: [
                                _HubItem(
                                  icon: Icons.how_to_reg_rounded,
                                  color: AppTheme.royalBlue,
                                  title: 'Student Attendance',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const StudentAttendanceScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.person_add_alt_1_rounded,
                                  color: AppTheme.emerald,
                                  title: 'Admissions',
                                  badgeCount: (dash.overview?['kpis']?['pending_admissions'] as int?) ?? 0,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AdmissionsManagementScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.auto_mode_rounded,
                                  color: AppTheme.royalBlue,
                                  title: 'Student Promotion',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const StudentPromotionScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.badge_rounded,
                                  color: AppTheme.emerald,
                                  title: 'Student ID Cards',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const StudentIdCardScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.verified_user_rounded,
                                  color: AppTheme.secondary,
                                  title: 'Certificates',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CertificateManagerScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.radar_rounded,
                                  color: AppTheme.purple,
                                  title: 'Syllabus & Homework',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const SyllabusHomeworkScreen()),
                                  ),
                                ),
                              ],
                            ),
                            _HubCategory(
                              title: 'Exams, Timetable & Faculty',
                              icon: Icons.calendar_month_rounded,
                              color: AppTheme.primary,
                              items: [
                                if (auth.isCoordinator || auth.isSuperOrAdmin) ...[
                                  _HubItem(
                                    icon: Icons.calendar_month_rounded,
                                    color: AppTheme.primary,
                                    title: 'Timetable Studio',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const RoutineMakerScreen()),
                                    ),
                                  ),
                                  _HubItem(
                                    icon: Icons.tune_rounded,
                                    color: AppTheme.blue,
                                    title: 'Coordinator Hub',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const CoordinatorHubScreen()),
                                    ),
                                  ),
                                  _HubItem(
                                    icon: Icons.badge_rounded,
                                    color: AppTheme.royalBlue,
                                    title: 'Teachers & Faculty',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const TeacherManagementScreen()),
                                    ),
                                  ),
                                ],
                                if (auth.isExamController || auth.isSuperOrAdmin) ...[
                                  _HubItem(
                                    icon: Icons.assignment_turned_in_rounded,
                                    color: AppTheme.secondary,
                                    title: 'Exam Controller',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const ExamControllerScreen()),
                                    ),
                                  ),
                                  _HubItem(
                                    icon: Icons.event_seat_rounded,
                                    color: AppTheme.royalBlue,
                                    title: 'Hall & Seat Plan',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const ExamHallPlanningScreen()),
                                    ),
                                  ),
                                ],
                                _HubItem(
                                  icon: Icons.event_note_rounded,
                                  color: AppTheme.primary,
                                  title: 'Calendar & Events',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AcademicCalendarScreen()),
                                  ),
                                ),
                              ],
                            ),
                            _HubCategory(
                              title: 'HR, Staff & Analytics',
                              icon: Icons.payments_rounded,
                              color: AppTheme.blue,
                              items: [
                                _HubItem(
                                  icon: Icons.payments_rounded,
                                  color: AppTheme.blue,
                                  title: 'HR & Payroll',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const StaffHrPayrollScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.event_busy_rounded,
                                  color: AppTheme.purple,
                                  title: 'Staff Leave',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const StaffLeaveManagementScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.analytics_rounded,
                                  color: AppTheme.royalBlue,
                                  title: 'Analytics & Reports',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AnalyticsReportsScreen()),
                                  ),
                                ),
                              ],
                            ),
                            _HubCategory(
                              title: 'Campus Facilities & Operations',
                              icon: Icons.apartment_rounded,
                              color: AppTheme.teal,
                              items: [
                                if (auth.isHostelManager || auth.isSuperOrAdmin)
                                  _HubItem(
                                    icon: Icons.bed_rounded,
                                    color: AppTheme.teal,
                                    title: 'Hostel Hub',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const HostelManagerScreen()),
                                    ),
                                  ),
                                if (auth.isTransportManager || auth.isSuperOrAdmin)
                                  _HubItem(
                                    icon: Icons.directions_bus_rounded,
                                    color: AppTheme.blue,
                                    title: 'Transport Hub',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const TransportManagerScreen()),
                                    ),
                                  ),
                                if (auth.isLibrarian || auth.isSuperOrAdmin)
                                  _HubItem(
                                    icon: Icons.local_library_rounded,
                                    color: const Color(0xFFC026D3),
                                    title: 'Library Hub',
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const LibrarianScreen()),
                                    ),
                                  ),
                              ],
                            ),
                            _HubCategory(
                              title: 'Safety, Welfare & Settings',
                              icon: Icons.shield_rounded,
                              color: AppTheme.crimson,
                              items: [
                                _HubItem(
                                  icon: Icons.security_rounded,
                                  color: AppTheme.emerald,
                                  title: 'Campus Visitors',
                                  badgeCount: (dash.overview?['kpis']?['active_visitors'] as int?) ?? 0,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const VisitorManagerScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.shield_outlined,
                                  color: AppTheme.amber,
                                  title: 'Discipline & Merits',
                                  badgeCount: (dash.overview?['kpis']?['pending_disciplinary_sign_offs'] as int?) ?? 0,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const DisciplinePastoralScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.local_hospital_rounded,
                                  color: AppTheme.rose,
                                  title: 'Campus Infirmary',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CampusInfirmaryScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.shield_rounded,
                                  color: AppTheme.crimson,
                                  title: 'Crisis SOS',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CrisisSosScreen()),
                                  ),
                                ),
                                _HubItem(
                                  icon: Icons.settings_suggest_rounded,
                                  color: AppTheme.purple,
                                  title: 'School Settings',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const SchoolSettingsScreen()),
                                  ),
                                ),
                              ],
                            ),
                          ].where((g) => g.items.isNotEmpty).toList();

                          return Column(
                            children: groups.map((group) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.darkCard : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: group.color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Icon(group.icon, size: 16, color: group.color),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            group.title,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: isDark ? Colors.white : AppTheme.dark,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: group.color.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${group.items.length}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: group.color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                        childAspectRatio: 0.96,
                                      ),
                                      itemCount: group.items.length,
                                      itemBuilder: (ctx, index) => _buildHubTile(
                                        context: ctx,
                                        item: group.items[index],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),

                      if (auth.canManageRbac) ...[
                        const SizedBox(height: 12),
                        _buildRbacTile(context),
                      ],

                      const SizedBox(height: 18),

                      // 7-Day Attendance Trend
                      const SectionHeader(title: '7-Day Attendance Trend'),
                      const SizedBox(height: 12),
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: SizedBox(
                          height: 180,
                          child: dash.attendanceTrend.isEmpty
                              ? const Center(child: Text('No attendance recorded this week', style: TextStyle(color: AppTheme.grey)))
                              : BarChart(
                                  BarChartData(
                                    alignment: BarChartAlignment.spaceAround,
                                    maxY: 100,
                                    barTouchData: BarTouchData(enabled: true),
                                    titlesData: FlTitlesData(
                                      show: true,
                                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      leftTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 28,
                                          interval: 25,
                                          getTitlesWidget: (val, _) => Text(
                                            '${val.toInt()}%',
                                            style: const TextStyle(fontSize: 10, color: AppTheme.grey),
                                          ),
                                        ),
                                      ),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          getTitlesWidget: (val, _) {
                                            final idx = val.toInt();
                                            if (idx >= 0 && idx < dash.attendanceTrend.length) {
                                              return Text(
                                                dash.attendanceTrend[idx]['day'],
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                              );
                                            }
                                            return const Text('');
                                          },
                                        ),
                                      ),
                                    ),
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    barGroups: dash.attendanceTrend.asMap().entries.map((entry) {
                                      final total = (entry.value['present'] as int) + (entry.value['absent'] as int);
                                      final pct = total > 0 ? ((entry.value['present'] as int) / total) * 100 : 85.0;
                                      return BarChartGroupData(
                                        x: entry.key,
                                        barRods: [
                                          BarChartRodData(
                                            toY: pct,
                                            gradient: AppTheme.primaryGradient,
                                            width: 14,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Recent Notices
                      const SectionHeader(title: 'Recent School Notices'),
                      const SizedBox(height: 12),
                      if (dash.recentNotices.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: Text('No recent notices published.', style: TextStyle(color: AppTheme.grey))),
                        )
                      else
                        ...dash.recentNotices.map((n) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n['title'] ?? 'School Circular',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: isDark ? Colors.white : AppTheme.dark,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          n['date'] ?? '',
                                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.primary),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    n['snippet'] ?? '',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.grey, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AuthProvider auth, DashboardProvider dash, ThemeProvider theme, bool isDark) {
    final roleName = auth.primaryRole.isNotEmpty ? auth.primaryRole.replaceAll('-', ' ').toUpperCase() : 'ADMIN';

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
            );
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.all(2),
            child: UserAvatar(
              photoUrl: auth.userPhoto,
              name: auth.adminName,
              radius: 20,
              fontSize: 16,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Namaste! 🇳🇵 • ${NepaliDateHelper.todayBsLong()}', style: const TextStyle(fontSize: 11, color: AppTheme.grey, fontWeight: FontWeight.w600)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      roleName,
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Welcome, ${auth.adminName} 👋',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppTheme.dark,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Container(
                margin: const EdgeInsets.only(top: 3),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.royalBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.royalBlue.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (resolveMediaUrl(auth.schoolLogo) != null)
                      UserAvatar(
                        photoUrl: auth.schoolLogo,
                        name: auth.schoolName,
                        radius: 8,
                        fontSize: 8,
                      )
                    else
                      const Icon(Icons.apartment_rounded, size: 11, color: AppTheme.royalBlue),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        auth.schoolName.isNotEmpty ? auth.schoolName : 'Main Campus',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.royalBlue),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Single Control Center Icon Button (replaces notification, theme, and 3-dot icons)
        Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              onTap: () => _showControlCenterSheet(context, auth, dash, theme),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFF8E8E93).withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: _ControlCenterIcon(
                    color: Colors.white,
                    cutoutColor: Color(0xFF8E8E93),
                    size: 16,
                  ),
                ),
              ),
            ),
            if (dash.unreadNotifications > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppTheme.crimson,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isDark ? AppTheme.darkCard : Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    dash.unreadNotifications > 9 ? '9+' : '${dash.unreadNotifications}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _showControlCenterSheet(
    BuildContext context,
    AuthProvider auth,
    DashboardProvider dash,
    ThemeProvider theme,
  ) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Control Center',
      barrierColor: Colors.black.withValues(alpha: 0.28),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim1, anim2) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isDark = theme.isDark;
            return GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Material(
                color: Colors.transparent,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Close pill at top-right
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: _glassPill(
                              radius: 20,
                              padding: const EdgeInsets.all(8),
                              child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                            ),
                          ),
                          const SizedBox(height: 18),
                          // GestureDetector absorbs taps inside the grid so tapping tiles doesn't dismiss
                          GestureDetector(
                            onTap: () {},
                            child: Column(
                              children: [
                                // Row 1: Two wide Liquid Glass pills (Notifications & Dark Mode)
                                Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () async {
                                          Navigator.pop(ctx);
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                                          );
                                          dash.refreshUnreadNotifications();
                                        },
                                        child: _glassPill(
                                          radius: 28,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 38,
                                                height: 38,
                                                decoration: BoxDecoration(
                                                  color: dash.unreadNotifications > 0
                                                      ? AppTheme.royalBlue
                                                      : Colors.white.withValues(alpha: 0.22),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(Icons.notifications_rounded, color: Colors.white, size: 20),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Alerts',
                                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                                    ),
                                                    Text(
                                                      dash.unreadNotifications > 0
                                                          ? '${dash.unreadNotifications} unread'
                                                          : 'All clear',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          theme.toggle();
                                          setSheetState(() {});
                                        },
                                        child: _glassPill(
                                          radius: 28,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 38,
                                                height: 38,
                                                decoration: BoxDecoration(
                                                  color: isDark
                                                      ? AppTheme.purple
                                                      : Colors.white.withValues(alpha: 0.22),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  isDark ? Icons.dark_mode_rounded : Icons.contrast_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Appearance',
                                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                                    ),
                                                    Text(
                                                      isDark ? 'Dark' : 'Light',
                                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Row 2: 4 Circular Liquid Glass Control Tiles
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildControlCircleTile(
                                      icon: Icons.qr_code_scanner_rounded,
                                      label: 'Scanner',
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerScreen()));
                                      },
                                    ),
                                    _buildControlCircleTile(
                                      icon: Icons.lock_rounded,
                                      label: 'App Lock',
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _showSecurityLockSheet(context);
                                      },
                                    ),
                                    _buildControlCircleTile(
                                      icon: Icons.settings_rounded,
                                      label: 'Settings',
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolSettingsScreen()));
                                      },
                                    ),
                                    _buildControlCircleTile(
                                      icon: Icons.logout_rounded,
                                      label: 'Sign Out',
                                      iconColor: const Color(0xFFFF8A80),
                                      onTap: () async {
                                        Navigator.pop(ctx);
                                        await auth.logout();
                                        if (context.mounted) {
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  Widget _glassPill({
    required double radius,
    required EdgeInsets padding,
    required Widget child,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF7A7A80).withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildControlCircleTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFF7A7A80).withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black38, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context, AuthProvider auth, DashboardProvider dash, ApprovalsProvider approvals, Map<String, dynamic> kpis, Map<String, dynamic> finance) {
    return GradientCard(
      colors: const [Color(0xFF6C3CE9), Color(0xFF8E24AA)],
      padding: const EdgeInsets.all(18),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.schoolName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dash.todayDate.isNotEmpty ? dash.todayDate : 'Command Center Overview',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (approvals.totalPending > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pending_actions_rounded, size: 14, color: AppTheme.gold),
                      const SizedBox(width: 4),
                      Text(
                        '${approvals.totalPending} Pending',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildHeroStat(
                  'Att. Rate',
                  '${kpis['student_att_rate'] ?? 0}%',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StudentAttendanceScreen()),
                    );
                  },
                ),
                Container(width: 1, height: 26, color: Colors.white.withOpacity(0.2)),
                _buildHeroStat(
                  'Staff On Duty',
                  '${kpis['teachers_present'] ?? 0}',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TeacherManagementScreen()),
                    );
                  },
                ),
                Container(width: 1, height: 26, color: Colors.white.withOpacity(0.2)),
                _buildHeroStat('Intake NPR', '${(finance['today_collection'] ?? 0).toInt()}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(String label, String value, {VoidCallback? onTap}) {
    final content = Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.75),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      );
    }
    return content;
  }

  Widget _buildApprovalsAlert(BuildContext context, ApprovalsProvider approvals, bool isDark) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ApprovalsScreen()),
        );
      },
      child: AppCard(
        padding: const EdgeInsets.all(14),
        color: isDark ? AppTheme.darkCard : const Color(0xFFFFF8F1),
        border: Border.all(color: AppTheme.orange.withOpacity(0.4), width: 1.2),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppTheme.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.warning_amber_rounded, color: AppTheme.orange, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${approvals.totalPending} Action Items Pending',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.orange,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${approvals.counts['leaves']} leaves, ${approvals.counts['expenses']} expenses, ${approvals.counts['admissions']} admissions',
                    style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.orange),
          ],
        ),
      ),
    );
  }

  Widget _buildHubTile({
    required BuildContext context,
    required _HubItem item,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeCount = item.badgeCount;
    return GestureDetector(
      onTap: item.onTap,
      child: AppCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      height: 1.2,
                      color: isDark ? Colors.white : AppTheme.dark,
                    ),
                  ),
                ],
              ),
            ),
            if (badgeCount != null && badgeCount > 0)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRbacTile(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RolesPermissionsScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E1E38), Color(0xFF13132B)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.gold, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Roles & Permissions Governance',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Assign roles & configure permissions for Coordinators, Accountants, and Staff',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppTheme.gold),
          ],
        ),
      ),
    );
  }

  void _showCampusSwitcherSheet(BuildContext context, AuthProvider auth, DashboardProvider dash) {
    final api = ApiService();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: FutureBuilder<ApiResponse<List<dynamic>>>(
            future: api.getAvailableSchools(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final schools = snapshot.data?.data ?? [];
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.12), shape: BoxShape.circle),
                        child: const Icon(Icons.apartment_rounded, color: AppTheme.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Switch Campus / Branch',
                              style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            const Text(
                              'Multi-campus administration without re-login',
                              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (schools.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: Text('No other branches found.', style: TextStyle(color: AppTheme.textMuted))),
                    )
                  else
                    ...schools.map((sch) {
                      final isCurrent = sch['is_current'] == true || (auth.school != null && auth.school!['id'] == sch['id']);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isCurrent ? AppTheme.royalBlue.withOpacity(0.06) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent ? AppTheme.royalBlue : Colors.grey.shade200,
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          leading: UserAvatar(
                            photoUrl: sch['logo_url'] ?? sch['logo'],
                            name: sch['name']?.toString() ?? 'S',
                            radius: 20,
                            fontSize: 14,
                          ),
                          title: Text(
                            sch['name'] ?? 'School Branch',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Text(
                            'Code: ${sch['code'] ?? 'N/A'} • ${sch['city'] ?? sch['address'] ?? 'Nepal'}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                          trailing: isCurrent
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: AppTheme.royalBlue, borderRadius: BorderRadius.circular(8)),
                                  child: const Text('ACTIVE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                )
                              : ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.royalBlue,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () async {
                                    Navigator.pop(ctx);
                                    final res = await api.switchActiveSchool(sch['id']);
                                    if (res.success) {
                                      auth.setActiveSchool(sch);
                                      await dash.fetchDashboard(silent: false);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Switched to ${sch['name']}')),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(res.message)),
                                      );
                                    }
                                  },
                                  child: const Text('Switch', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                        ),
                      );
                    }).toList(),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showSecurityLockSheet(BuildContext context) {
    final sec = AppSecurityService();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.crimson.withOpacity(0.12), shape: BoxShape.circle),
                        child: const Icon(Icons.security_rounded, color: AppTheme.crimson, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Executive App Security & Privacy',
                              style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const Text(
                              'Biometric FaceID / Fingerprint & 2-min Auto Lock',
                              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.crimson,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                      label: const Text('Lock App Immediately', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        sec.lockApp();
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Biometric & PIN Lock Protection',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Locks screen on launch and after 2 minutes in background.',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                      value: sec.isLockEnabled,
                      activeColor: AppTheme.royalBlue,
                      onChanged: (enabled) async {
                        await sec.setLockEnabled(enabled);
                        setSheetState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: const Icon(Icons.pin_rounded, color: AppTheme.royalBlue),
                    title: const Text('Executive Master PIN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Default PIN: 1234. Tap to change.', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showChangePinDialog(context);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showChangePinDialog(BuildContext context) {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Change 4-Digit Master PIN', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New 4-Digit PIN', hintText: 'e.g. 5678'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
            onPressed: () async {
              if (pinCtrl.text.trim().length == 4) {
                await AppSecurityService().setLockEnabled(true, pin: pinCtrl.text.trim());
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Master PIN updated successfully!')));
              }
            },
            child: const Text('Save PIN', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ControlCenterIcon extends StatelessWidget {
  final Color color;
  final Color cutoutColor;
  final double size;

  const _ControlCenterIcon({
    this.color = Colors.white,
    this.cutoutColor = const Color(0xFF8E8E93),
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    final pillW = size;
    final pillH = size * 0.42;
    final dotSize = pillH * 0.62;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top pill: white outline with white left dot
        Container(
          width: pillW,
          height: pillH,
          padding: EdgeInsets.symmetric(horizontal: pillH * 0.16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(pillH / 2),
            border: Border.all(color: color, width: 1.6),
          ),
          alignment: Alignment.centerLeft,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SizedBox(height: size * 0.12),
        // Bottom pill: solid white with cutout right dot
        Container(
          width: pillW,
          height: pillH,
          padding: EdgeInsets.symmetric(horizontal: pillH * 0.16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(pillH / 2),
          ),
          alignment: Alignment.centerRight,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF3A3A3C)
                  : cutoutColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

class _HubItem {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  final int? badgeCount;

  const _HubItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.badgeCount,
  });
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppTheme.dark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _HubCategory {
  final String title;
  final IconData icon;
  final Color color;
  final List<_HubItem> items;

  const _HubCategory({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });
}
