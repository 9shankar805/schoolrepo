import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/school_config.dart';
import '../utils/nepali_date_helper.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../widgets/common_widgets.dart';

import 'notifications_screen.dart';
import 'bus_tracking_screen.dart';
import 'grades_screen.dart';
import 'attendance_screen.dart';
import 'exams_screen.dart';
import 'assignments_screen.dart';
import 'report_card_screen.dart';
import 'teacher_contact_screen.dart';
import 'meeting_screen.dart';
import 'events_screen.dart';
import 'health_screen.dart';
import 'behavior_screen.dart';
import 'leave_request_screen.dart';
import 'schedule_screen.dart';
import 'fees_screen.dart';
import 'feedback_complaint_screen.dart';
import 'documents_screen.dart';
import 'study_material_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _servicesListView = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final child = api.selectedChild;
    final unread = api.unreadNotificationsCount;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => api.loadAllData(),
          color: AppTheme.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (api.isLoading)
                const SliverToBoxAdapter(child: AppLinearLoader()),
              SliverToBoxAdapter(
                child: _buildHeader(context, api, isDark, unread),
              ),
              SliverToBoxAdapter(
                child: _buildChildSelector(api, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildChildSummaryCard(context, child, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildPendingFeeBanner(context, api, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildBusLiveTicker(context, api, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildServicesGrid(context, api, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildTodaySchedule(context, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildUpcomingExamCard(context, api, isDark),
              ),
              SliverToBoxAdapter(
                child: _buildRecentAlerts(context, api, isDark),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ApiProvider api, bool isDark, int unread) {
    final profile = api.userProfile;
    final parentName = profile?['name'] ?? profile?['full_name'] ?? 'Parent Account';
    final initials = parentName.isNotEmpty ? parentName[0].toUpperCase() : 'P';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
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
                  'Welcome back,',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  parentName
                      .toString()
                      .split(' ')
                      .where((w) => w.isNotEmpty)
                      .map((w) => w[0].toUpperCase() + w.substring(1))
                      .join(' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: isDark ? Colors.white : AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0),
                      width: 1.0,
                    ),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(
                    'assets/icons/3d/bell.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.notifications_none_rounded,
                      color: isDark ? Colors.white : AppTheme.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
                if (unread > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          width: 2,
                        ),
                      ),
                      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                      child: Center(
                        child: Text(
                          unread > 9 ? '9+' : '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildSelector(ApiProvider api, bool isDark) {
    if (api.children.length <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: api.children.map((child) {
            final isSelected = child.id == api.selectedChild.id;
            final displayName = child.firstName.isNotEmpty ? child.firstName : child.name.split(' ').first;
            final gradeTag = child.grade.replaceAll('Grade ', 'Gr ');
            final childInitial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';

            return GestureDetector(
              onTap: () => api.selectChild(child),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.fromLTRB(6, 5, 13, 5),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected
                      ? null
                      : (isDark ? AppTheme.darkCard : Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : (isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                    width: 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF4F46E5).withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [
                          if (!isDark)
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                        ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.22)
                            : const Color(0xFFEEF2FF),
                      ),
                      child: Center(
                        child: Text(
                          childInitial,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : const Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$displayName • $gradeTag',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : AppTheme.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildChildSummaryCard(BuildContext context, Child child, bool isDark) {
    const cardBgColor = Color(0xFF4F46E5);
    const cardGradient = LinearGradient(
      colors: [Color(0xFF4338CA), Color(0xFF5B4CF5), Color(0xFF7C3AED)],
      stops: [0.0, 0.55, 1.0],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          gradient: cardGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: cardBgColor.withValues(alpha: 0.34),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.16),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              // Ambient glow orb top-right
              Positioned(
                top: -45,
                right: -45,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.18),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Subtle concentric rings
              Positioned(
                top: -36,
                right: -36,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                      width: 14,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -60,
                left: -50,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF38BDF8).withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -65,
                right: -65,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 16,
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Overline: School Branding & Active Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: child.schoolLogo.isNotEmpty
                                      ? Image.network(
                                          child.schoolLogo,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Image.asset(
                                            'assets/icons/icon.jpg',
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Icon(
                                              Icons.school_outlined,
                                              size: 13,
                                              color: Colors.white.withValues(alpha: 0.85),
                                            ),
                                          ),
                                        )
                                      : Image.asset(
                                          'assets/icons/icon.jpg',
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Icon(
                                            Icons.school_outlined,
                                            size: 13,
                                            color: Colors.white.withValues(alpha: 0.85),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  child.schoolName.isNotEmpty ? child.schoolName : SchoolConfig.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white.withValues(alpha: 0.95),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.0,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified_rounded, size: 11, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'ACTIVE',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Student Row: Elevated Avatar + Name + Frosted Class/Section Chips
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.75),
                                Colors.white.withValues(alpha: 0.2),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: child.photo.startsWith('http')
                                ? ClipOval(
                                    child: Image.network(
                                      child.photo,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          child.avatar,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      child.avatar,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                child.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (child.grade.isNotEmpty)
                                    _heroBadgeChip(child.grade),
                                  if (child.section.isNotEmpty)
                                    _heroBadgeChip(child.section),
                                  if (child.rollNo.isNotEmpty)
                                    _heroBadgeChip('Roll #${child.rollNo}'),
                                  if (child.grade.isEmpty && child.section.isEmpty)
                                    _heroBadgeChip('Student Profile'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Floating Frosted Metric Dock
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF16191E).withValues(alpha: 0.94)
                            : Colors.white.withValues(alpha: 0.97),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.10),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _FintechStatTile(
                              imageAsset: 'assets/icons/3d/star.png',
                              icon: Icons.calendar_today_rounded,
                              iconColor: const Color(0xFF4F46E5),
                              label: 'GPA',
                              value: child.gpa > 0 ? child.gpa.toStringAsFixed(2) : '—',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const GradesScreen()),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: isDark ? const Color(0xFF2E3440) : const Color(0xFFE5E7EB),
                          ),
                          Expanded(
                            child: _FintechStatTile(
                              imageAsset: 'assets/icons/3d/fluent_clipboard.png',
                              icon: Icons.how_to_reg_rounded,
                              iconColor: const Color(0xFF059669),
                              label: 'Attendance',
                              value: '${(child.attendance * 100).toInt()}%',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: isDark ? const Color(0xFF2E3440) : const Color(0xFFE5E7EB),
                          ),
                          Expanded(
                            child: _FintechStatTile(
                              imageAsset: 'assets/icons/3d/medal.png',
                              icon: Icons.workspace_premium_outlined,
                              iconColor: const Color(0xFFD97706),
                              label: 'Class Rank',
                              value: child.rank > 0 ? '#${child.rank}' : '—',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ReportCardScreen()),
                              ),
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
      ),
    );
  }

  Widget _heroBadgeChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
          width: 0.8,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.95),
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  Widget _buildPendingFeeBanner(BuildContext context, ApiProvider api, bool isDark) {
    final pendingFees = api.fees.where((f) => f.status.toLowerCase() == 'pending').toList();
    if (pendingFees.isEmpty) return const SizedBox.shrink();

    final double totalPending = pendingFees.fold(0.0, (sum, f) => sum + f.dueAmount);
    final firstDue = pendingFees.first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.orangeLight,
          borderRadius: BorderRadius.circular(AppTheme.radiusOuter),
          border: Border.all(
            color: isDark ? AppTheme.darkBorder : const Color(0xFFFDE68A),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Image.asset(
                'assets/icons/3d/wallet.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.payment_rounded,
                  color: AppTheme.orange,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fee Due: NPR ${totalPending.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.orange,
                    ),
                  ),
                  Text(
                    'Due by ${NepaliDateHelper.toBs(firstDue.dueDate)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FeesScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.orange,
                  borderRadius: BorderRadius.circular(AppTheme.radiusInner),
                ),
                child: const Text(
                  'Pay Now',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusLiveTicker(BuildContext context, ApiProvider api, bool isDark) {
    final bus = api.busInfo;
    if (bus == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: AppCard(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BusTrackingScreen()),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(AppTheme.radiusInner),
              ),
              child: Image.asset(
                'assets/icons/3d/bus_travel.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.directions_bus_outlined,
                  color: AppTheme.primary,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        bus.busNumber,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      StatusBadge(label: 'ETA ${bus.eta}', color: AppTheme.primary),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Next: ${bus.nextStop}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.white38 : AppTheme.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServicesGrid(BuildContext context, ApiProvider api, bool isDark) {
    final pendingAssignments = api.assignments.where((a) => !a.isCompleted).length;
    final nextExamDays = api.exams.isNotEmpty ? api.exams.first.daysLeft : null;
    final pendingLeaves = api.leaveRequests.where((l) => l.status.toLowerCase() == 'pending').length;
    final upcomingMeetings = api.meetings.where((m) => m.status.toLowerCase() != 'cancelled' && m.status.toLowerCase() != 'completed').length;
    final attendancePct = (api.selectedChild.attendance * 100).toInt();

    final modules = [
      {
        'label': 'Timetable',
        'subtitle': 'Exams and Class Routine',
        'icon': Icons.schedule_rounded,
        'image': 'assets/icons/3d/clock.png',
        'color': const Color(0xFFEEF2FF),
        'border': const Color(0xFFE0E7FF),
        'screen': const ScheduleScreen(),
      },
      {
        'label': 'Homework',
        'subtitle': 'Daily Homework & Assignments',
        'icon': Icons.assignment_outlined,
        'image': 'assets/icons/3d/homework.png',
        'color': const Color(0xFFEFF6FF),
        'border': const Color(0xFFDBEAFE),
        'screen': const AssignmentsScreen(),
        'badge': pendingAssignments > 0 ? '$pendingAssignments' : null,
      },
      {
        'label': 'Attendance',
        'subtitle': 'Monthly and Aggregate Reports',
        'icon': Icons.how_to_reg_rounded,
        'image': 'assets/icons/3d/fluent_clipboard.png',
        'color': const Color(0xFFECFDF5),
        'border': const Color(0xFFA7F3D0),
        'screen': const AttendanceScreen(),
        'badge': attendancePct > 0 ? '$attendancePct%' : null,
      },
      {
        'label': 'Report Card',
        'subtitle': 'View Exam Results & Transcripts',
        'icon': Icons.description_outlined,
        'image': 'assets/icons/3d/report_card_icon.png',
        'color': const Color(0xFFFFFBEB),
        'border': const Color(0xFFFDE68A),
        'screen': const ReportCardScreen(),
      },
      {
        'label': 'Account',
        'subtitle': 'Monthly Bills and Receipts',
        'icon': Icons.account_balance_wallet_outlined,
        'image': 'assets/icons/3d/wallet.png',
        'color': const Color(0xFFEEF2FF),
        'border': const Color(0xFFC7D2FE),
        'screen': const FeesScreen(),
      },
      {
        'label': 'Exams',
        'subtitle': 'Upcoming Exam Schedule',
        'icon': Icons.quiz_outlined,
        'image': 'assets/icons/3d/target.png',
        'color': const Color(0xFFF5F3FF),
        'border': const Color(0xFFEDE9FE),
        'screen': const ExamsScreen(),
        'badge': nextExamDays != null ? '${nextExamDays}d' : null,
      },
      {
        'label': 'Events',
        'subtitle': 'Programs and School Activities',
        'icon': Icons.celebration_outlined,
        'image': 'assets/icons/3d/events_icon.png',
        'color': const Color(0xFFFFF7ED),
        'border': const Color(0xFFFED7AA),
        'screen': const EventsScreen(),
        'badge': api.events.isNotEmpty ? '${api.events.length}' : null,
      },
      {
        'label': 'Documents',
        'subtitle': 'Upload Records & Apply Cert. / TC',
        'icon': Icons.folder_copy_outlined,
        'image': 'assets/icons/3d/documents_icon.png',
        'color': const Color(0xFFF0FDF4),
        'border': const Color(0xFFBBF7D0),
        'screen': const DocumentsScreen(),
      },
      {
        'label': 'Study Notes',
        'subtitle': 'Download Class Notes & Videos',
        'icon': Icons.menu_book_outlined,
        'image': 'assets/icons/3d/study_notes_icon.png',
        'color': const Color(0xFFEEF2FF),
        'border': const Color(0xFFC7D2FE),
        'screen': const StudyMaterialScreen(),
      },
      {
        'label': 'Live Bus Tracking',
        'subtitle': 'Track Bus Route and Location',
        'icon': Icons.directions_bus_outlined,
        'image': 'assets/icons/3d/bus_travel.png',
        'color': const Color(0xFFF0F9FF),
        'border': const Color(0xFFBAE6FD),
        'screen': const BusTrackingScreen(),
      },
      {
        'label': 'Leave Note',
        'subtitle': 'Send Absent & Leave Request',
        'icon': Icons.event_busy_outlined,
        'image': 'assets/icons/3d/leave_icon.png',
        'color': const Color(0xFFFEF2F2),
        'border': const Color(0xFFFECACA),
        'screen': const LeaveRequestScreen(),
        'badge': pendingLeaves > 0 ? '$pendingLeaves' : null,
      },
      {
        'label': 'Meetings',
        'subtitle': 'PTM Schedule & Requests',
        'icon': Icons.calendar_month_outlined,
        'image': 'assets/icons/3d/calendar.png',
        'color': const Color(0xFFEEF2FF),
        'border': const Color(0xFFE0E7FF),
        'screen': const MeetingScreen(),
        'badge': upcomingMeetings > 0 ? '$upcomingMeetings' : null,
      },
      {
        'label': 'Faculty',
        'subtitle': 'Subject Teachers Directory',
        'icon': Icons.people_outline_rounded,
        'image': 'assets/icons/3d/student_info.png',
        'color': const Color(0xFFF0FDFA),
        'border': const Color(0xFFCCFBF1),
        'screen': const TeacherContactScreen(),
      },
      {
        'label': 'Behavior',
        'subtitle': 'Merits, Awards & Conduct',
        'icon': Icons.emoji_events_outlined,
        'image': 'assets/icons/3d/behavior_icon.png',
        'color': const Color(0xFFFFFBEB),
        'border': const Color(0xFFFDE68A),
        'screen': const BehaviorScreen(),
        'badge': api.behaviorRecords.isNotEmpty ? '${api.behaviorRecords.length}' : null,
      },
      {
        'label': 'Health',
        'subtitle': 'Medical Profile & Vaccinations',
        'icon': Icons.health_and_safety_outlined,
        'image': 'assets/icons/3d/heart.png',
        'color': const Color(0xFFECFDF5),
        'border': const Color(0xFFA7F3D0),
        'screen': const HealthScreen(),
      },
      {
        'label': 'Feedback',
        'subtitle': 'Send Comments & Suggestions',
        'icon': Icons.rate_review_outlined,
        'image': 'assets/icons/3d/feedback_icon.png',
        'color': const Color(0xFFFFFBEB),
        'border': const Color(0xFFFDE68A),
        'screen': const FeedbackComplaintScreen(initialTab: 1),
      },
      {
        'label': 'Complaints',
        'subtitle': 'Report Issues to School Admin',
        'icon': Icons.support_agent_rounded,
        'image': 'assets/icons/3d/complaint_icon.png',
        'color': const Color(0xFFFEF2F2),
        'border': const Color(0xFFFECACA),
        'screen': const FeedbackComplaintScreen(initialTab: 0),
      },
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Menu',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => setState(() => _servicesListView = true),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Icon(
                          Icons.view_agenda_outlined,
                          size: 16,
                          color: _servicesListView ? AppTheme.primary : AppTheme.grey,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _servicesListView = false),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Icon(
                          Icons.grid_view_rounded,
                          size: 16,
                          color: !_servicesListView ? AppTheme.primary : AppTheme.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_servicesListView)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: modules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final m = modules[i];
                final badge = m['badge'] as String?;
                return Material(
                  color: isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => m['screen'] as Widget),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFEDF0F5)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 42,
                            height: 42,
                            child: Image.asset(
                              m['image'] as String,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Icon(
                                m['icon'] as IconData,
                                color: AppTheme.primary,
                                size: 26,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m['label'] as String,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (m['subtitle'] as String?) ?? '',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (badge != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
                                style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Icon(
                            Icons.chevron_right_rounded,
                            color: isDark ? Colors.white38 : const Color(0xFFCBD5E1),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            )
          else
            GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 10,
              childAspectRatio: 0.9,
            ),
            itemCount: modules.length,
            itemBuilder: (_, i) {
              final m = modules[i];
              final badge = m['badge'] as String?;
              final cardColor = m['color'] as Color;
              final borderColor = m['border'] as Color;
              final bg = isDark
                  ? Color.alphaBlend(cardColor.withValues(alpha: 0.16), AppTheme.darkCard)
                  : cardColor;
              final border = isDark ? cardColor.withValues(alpha: 0.3) : borderColor;

              return InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => m['screen'] as Widget),
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusInner),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border, width: 1.0),
                            boxShadow: [
                              BoxShadow(
                                color: isDark
                                    ? Colors.black.withValues(alpha: 0.2)
                                    : cardColor.withValues(alpha: 0.45),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            m['image'] as String,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, __, ___) => Icon(
                              m['icon'] as IconData,
                              color: isDark ? Colors.white70 : AppTheme.textPrimary,
                              size: 22,
                            ),
                          ),
                        ),
                        if (badge != null)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m['label'] as String,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white70 : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySchedule(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: "Today's Schedule",
            actionLabel: 'Full Routine',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScheduleScreen()),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.event_note_rounded,
                  color: isDark ? Colors.white54 : AppTheme.textMuted,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No class timetable published for today yet.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingExamCard(BuildContext context, ApiProvider api, bool isDark) {
    final exam = api.exams.isNotEmpty ? api.exams.first : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Upcoming Examination',
            actionLabel: 'All Exams',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExamsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExamsScreen()),
            ),
            padding: const EdgeInsets.all(14),
            child: exam == null
                ? const Text('No upcoming exams scheduled.')
                : Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurface : AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(AppTheme.radiusInner),
                        ),
                        child: Image.asset(
                          'assets/icons/3d/bulb.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.quiz_outlined,
                            color: AppTheme.primary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam.subject,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${exam.type} • ${NepaliDateHelper.toBs(exam.date)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: '${exam.daysLeft}d left',
                        color: exam.daysLeft <= 3 ? AppTheme.red : AppTheme.orange,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAlerts(BuildContext context, ApiProvider api, bool isDark) {
    final recent = api.notifications.take(2).toList();
    if (recent.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'School Notices',
            actionLabel: 'All Notices',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: recent.asMap().entries.map((entry) {
                final idx = entry.key;
                final n = entry.value;
                final isLast = idx == recent.length - 1;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Image.asset(
                              'assets/icons/3d/megaphone.png',
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.campaign_outlined,
                                color: isDark ? Colors.white70 : AppTheme.textSecondary,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  n.title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  n.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textSecondary,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            n.time,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Divider(
                        height: 1,
                        color: isDark ? AppTheme.darkBorder : AppTheme.border,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}



class _FintechStatTile extends StatelessWidget {
  final String imageAsset;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _FintechStatTile({
    required this.imageAsset,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => Icon(
                  icon,
                  size: 16,
                  color: iconColor,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                      letterSpacing: -0.2,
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
}
