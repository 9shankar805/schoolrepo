import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

import 'grades_screen.dart';
import 'attendance_screen.dart';
import 'assignments_screen.dart';
import 'exams_screen.dart';
import 'schedule_screen.dart';
import 'health_screen.dart';
import 'behavior_screen.dart';
import 'report_card_screen.dart';

class ChildrenScreen extends StatefulWidget {
  const ChildrenScreen({super.key});
  @override
  State<ChildrenScreen> createState() => _ChildrenScreenState();
}

class _ChildrenScreenState extends State<ChildrenScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final children = api.children;
    final child = api.selectedChild;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded),
            tooltip: 'Edit Student & Family Info',
            onPressed: () => _showEditChildSheet(context, child),
          ),
          IconButton(
            icon: const Icon(Icons.badge_outlined),
            tooltip: 'Digital Student ID',
            onPressed: () => _showDigitalIdCard(context, child),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Multi-child switcher
            if (children.length > 1) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: children.map((c) {
                    final isSelected = c.id == child.id;
                    return GestureDetector(
                      onTap: () => api.selectChild(c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppTheme.primaryGradient : null,
                          color: isSelected ? null : (isDark ? AppTheme.darkCard : Colors.white),
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          border: Border.all(
                            color: isSelected ? Colors.transparent : (isDark ? AppTheme.darkBorder : const Color(0xFFE5E9F0)),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected ? AppTheme.primary.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          c.name.split(' ').first,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppTheme.dark),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Student Hero Info Card
            GradientCard(
              colors: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white24,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: Center(
                          child: Text(
                            child.avatar,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              child.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${child.grade} • ${child.section}',
                              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Roll No: ${child.rollNo} • Adm: ${child.admissionNo}',
                              style: const TextStyle(color: Colors.white60, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _DetailBadge(icon: Icons.bloodtype_outlined, text: child.bloodGroup),
                        _DetailBadge(icon: Icons.cake_outlined, text: child.birthday),
                        _DetailBadge(icon: Icons.wc_outlined, text: child.gender),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Stat Metrics
            Row(
              children: [
                MetricStatCard(
                  label: 'GPA Score',
                  value: child.gpa.toStringAsFixed(2),
                  icon: Icons.star_rounded,
                  color: AppTheme.amber,
                  subtitle: 'Top 5% in class',
                ),
                const SizedBox(width: 10),
                MetricStatCard(
                  label: 'Attendance',
                  value: '${(child.attendance * 100).toInt()}%',
                  icon: Icons.how_to_reg_rounded,
                  color: AppTheme.green,
                  subtitle: 'Regular',
                ),
                const SizedBox(width: 10),
                MetricStatCard(
                  label: 'Class Rank',
                  value: '#${child.rank}',
                  icon: Icons.emoji_events_rounded,
                  color: AppTheme.primary,
                  subtitle: 'Out of 42',
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Academic modules quick tiles
            const SectionHeader(title: 'Academic & Performance Services', icon: Icons.school_outlined),
            const SizedBox(height: 12),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/leaderboard.png',
              icon: Icons.bar_chart_rounded,
              label: 'Grades & Terminal Marks',
              subtitle: 'Current GPA: ${child.gpa.toStringAsFixed(2)} • Top 5% standing',
              color: AppTheme.blue,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GradesScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/report_card_icon.png',
              icon: Icons.description_outlined,
              label: 'Terminal Report Card',
              subtitle: 'Official digital marksheet & teacher remarks',
              color: AppTheme.purple,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportCardScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/fluent_clipboard.png',
              icon: Icons.how_to_reg_rounded,
              label: 'Attendance Log',
              subtitle: '${(child.attendance * 100).toInt()}% total attendance across subjects',
              color: AppTheme.green,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/homework.png',
              icon: Icons.assignment_outlined,
              label: 'Assignments & Homework',
              subtitle: '${api.assignments.where((a) => !a.isCompleted).length} tasks pending submission',
              color: AppTheme.primary,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignmentsScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/target.png',
              icon: Icons.quiz_outlined,
              label: 'Exams & Term Schedules',
              subtitle: '${api.exams.length} scheduled tests & examinations',
              color: AppTheme.coral,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExamsScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/calendar.png',
              icon: Icons.calendar_month_rounded,
              label: 'Weekly Class Routine',
              subtitle: 'Period timings, room numbers & faculty schedule',
              color: AppTheme.teal,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/heart.png',
              icon: Icons.health_and_safety_outlined,
              label: 'Health & Immunization Record',
              subtitle: 'Medical profile, allergies & nurse clinic visits',
              color: AppTheme.green,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthScreen())),
            ),
            _AcademicTile(
              imageAsset: 'assets/icons/3d/behavior_icon.png',
              icon: Icons.emoji_events_outlined,
              label: 'Behavior & Merits',
              subtitle: 'Merit points, conduct timeline & commendations',
              color: AppTheme.orange,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BehaviorScreen())),
            ),
            const SizedBox(height: 24),

            // Subject Grade list
            SectionHeader(
              title: 'Subject Performance', icon: Icons.menu_book_outlined,
              actionLabel: 'Details',
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GradesScreen())),
            ),
            const SizedBox(height: 12),
            ...api.subjects.map((sub) => _SubjectRow(subject: sub)),
          ],
        ),
      ),
    );
  }

  void _showEditChildSheet(BuildContext context, Child child) {
    final dobCtrl = TextEditingController(text: child.birthday);
    final bloodCtrl = TextEditingController(text: child.bloodGroup);
    final genderCtrl = TextEditingController(text: child.gender);
    final phoneCtrl = TextEditingController(text: child.phone);
    final addressCtrl = TextEditingController(text: child.address.isNotEmpty ? child.address : child.parentAddress);
    final fatherNameCtrl = TextEditingController(text: child.fatherName);
    final fatherPhoneCtrl = TextEditingController(text: child.fatherPhone);
    final motherNameCtrl = TextEditingController(text: child.motherName);
    final motherPhoneCtrl = TextEditingController(text: child.motherPhone);
    bool saving = false;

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
                      Expanded(
                        child: Text(
                          'Edit ${child.firstName.isNotEmpty ? child.firstName : child.name}\'s Details',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dobCtrl,
                    readOnly: true,
                    onTap: () async {
                      final parsed = DateTime.tryParse(dobCtrl.text) ?? DateTime(2012, 5, 14);
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: parsed,
                        firstDate: DateTime(1995),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setSheetState(() {
                          dobCtrl.text = picked.toIso8601String().split('T').first;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Date of Birth (YYYY-MM-DD)',
                      prefixIcon: const Icon(Icons.cake_outlined, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: bloodCtrl,
                          decoration: InputDecoration(
                            labelText: 'Blood Group',
                            filled: true,
                            fillColor: fillColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: genderCtrl,
                          decoration: InputDecoration(
                            labelText: 'Gender',
                            filled: true,
                            fillColor: fillColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: fatherNameCtrl,
                    decoration: InputDecoration(
                      labelText: "Father's Name",
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: fatherPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Father's Phone",
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: motherNameCtrl,
                    decoration: InputDecoration(
                      labelText: "Mother's Name",
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: motherPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Mother's Phone",
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Student / Contact Phone',
                      prefixIcon: const Icon(Icons.call_outlined, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: addressCtrl,
                    decoration: InputDecoration(
                      labelText: 'Home Address',
                      prefixIcon: const Icon(Icons.home_outlined, size: 20),
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: saving || child.id == null
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              final ok = await ApiService.updateChild(child.id!, {
                                'birthday': dobCtrl.text.trim(),
                                'blood_type': bloodCtrl.text.trim(),
                                'gender': genderCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim(),
                                'address': addressCtrl.text.trim(),
                                'father_name': fatherNameCtrl.text.trim(),
                                'father_phone': fatherPhoneCtrl.text.trim(),
                                'mother_name': motherNameCtrl.text.trim(),
                                'mother_phone': motherPhoneCtrl.text.trim(),
                                'parent_address': addressCtrl.text.trim(),
                              });
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                context.read<ApiProvider>().loadAllData();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Student & family details updated!'
                                          : 'Could not update student details on server.',
                                    ),
                                    backgroundColor: ok ? AppTheme.green : AppTheme.red,
                                  ),
                                );
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Save Student & Family Info'),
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

  void _showDigitalIdCard(BuildContext context, Child child) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusControl)),
        contentPadding: const EdgeInsets.all(20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: Image.asset(
                            'assets/icons/icon.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.school, color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          child.schoolName,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white24,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            child.avatar,
                            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              child.name,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                            Text(
                              '${child.grade} • ${child.section}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            Text(
                              'Roll: ${child.rollNo} • Adm: ${child.admissionNo}',
                              style: const TextStyle(color: Colors.white60, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text('Blood: ${child.bloodGroup}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                        const Text('Valid: 2081-2082', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_2_rounded, size: 48, color: AppTheme.primary),
                SizedBox(width: 10),
                Text('Verified Student ID\nNepal School Hub', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
}

class _DetailBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  const _DetailBadge({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 14),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _AcademicTile extends StatelessWidget {
  final String? imageAsset;
  final IconData icon;
  final String label, subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AcademicTile({
    this.imageAsset,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              padding: imageAsset != null ? const EdgeInsets.all(6) : EdgeInsets.zero,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: imageAsset != null
                  ? Image.asset(
                      imageAsset!,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => Icon(icon, color: color, size: 22),
                    )
                  : Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  final SubjectGrade subject;
  const _SubjectRow({required this.subject});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Color(subject.colorHex).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(subjectIcon(subject.iconCode), size: 22, color: Color(subject.colorHex)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(subject.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      GradeBadge(grade: subject.grade),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: subject.progress,
                      backgroundColor: AppTheme.greyLight,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(subject.colorHex)),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(subject.teacher, style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                      Text('${subject.score.toInt()}%', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(subject.colorHex))),
                    ],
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
