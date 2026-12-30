import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/api_provider.dart';
import '../widgets/common_widgets.dart';
import '../main.dart';
import 'login_screen.dart';
import 'report_card_screen.dart';
import 'teacher_contact_screen.dart';
import 'meeting_screen.dart';
import 'events_screen.dart';
import 'health_screen.dart';
import 'behavior_screen.dart';
import 'leave_request_screen.dart';
import 'bus_tracking_screen.dart';
import 'feedback_complaint_screen.dart';
import 'documents_screen.dart';
import 'study_material_screen.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'English';
  bool _biometricsEnabled = false;

  @override
  Widget build(BuildContext context) {
    final themeProvider = ParentsApp.of(context)?.themeProvider;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final profile = api.userProfile;
    final children = api.children;

    final parentName = profile?['name'] ?? profile?['full_name'] ?? 'Parent Account';
    final parentEmail = profile?['email'] ?? 'parent@nepalschoolhub.com';
    final parentPhone = profile?['phone']?.toString() ?? '';
    final parentAddress = profile?['address']?.toString() ?? '';
    final initials = parentName.isNotEmpty ? parentName[0].toUpperCase() : 'P';

    final double totalPending = api.fees
        .where((f) => f.status.toLowerCase() == 'pending')
        .fold(0.0, (sum, f) => sum + f.dueAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Account & Settings'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            tooltip: 'Toggle Theme',
            onPressed: () => themeProvider?.toggle(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          children: [
            // Parent Profile Hero Card
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppTheme.primaryGradient,
                          border: Border.all(color: AppTheme.primary, width: 3),
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showEditProfileDialog(
                          context,
                          parentName,
                          parentEmail,
                          parentPhone,
                          parentAddress,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.edit, size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    parentName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(parentEmail, style: const TextStyle(fontSize: 12, color: AppTheme.grey)),
                  const SizedBox(height: 8),
                  PillBadge(
                    label: 'Verified Parent / Guardian',
                    color: isDark ? AppTheme.primary.withValues(alpha: 0.22) : AppTheme.primaryLight,
                    textColor: isDark ? AppTheme.accent : AppTheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkSurface : AppTheme.lightBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _ProfileStat(label: 'Children', value: '${children.length} Registered'),
                        Container(width: 1, height: 24, color: AppTheme.grey.withValues(alpha: 0.3)),
                        _ProfileStat(label: 'Pending Fees', value: 'NPR ${totalPending.toInt()}'),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 20),

            // Registered Children Section
            const SectionHeader(title: 'Registered Students', icon: Icons.family_restroom_outlined),
            const SizedBox(height: 12),
            ...children.map((c) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => api.selectChild(c),
                  border: c.id == api.selectedChild.id ? Border.all(color: AppTheme.primary, width: 1.5) : null,
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(c.colorHex).withValues(alpha: 0.15),
                        ),
                        child: Center(
                          child: Text(
                            c.avatar,
                            style: TextStyle(fontWeight: FontWeight.w900, color: Color(c.colorHex), fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                            Text('${c.grade} • ${c.section}', style: const TextStyle(fontSize: 11, color: AppTheme.grey)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('GPA ${c.gpa.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                          Text('Rank #${c.rank}', style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),

            // App Services Navigation
            const SectionHeader(title: 'School Portal Services', icon: Icons.school_outlined),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/report_card_icon.png',
                    icon: Icons.description_outlined,
                    label: 'Academic Report Card',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportCardScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/student_info.png',
                    icon: Icons.people_outline_rounded,
                    label: 'Faculty & Teacher Directory',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeacherContactScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/calendar.png',
                    icon: Icons.event_outlined,
                    label: '1-on-1 Parent-Teacher Meetings',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MeetingScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/events_icon.png',
                    icon: Icons.celebration_outlined,
                    label: 'School Events & Activities',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/heart.png',
                    icon: Icons.health_and_safety_outlined,
                    label: 'Health & Medical Vault',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/behavior_icon.png',
                    icon: Icons.emoji_events_outlined,
                    label: 'Conduct & Merit Awards',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BehaviorScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/leave_icon.png',
                    icon: Icons.event_busy_outlined,
                    label: 'Student Leave Applications',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaveRequestScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/bus_travel.png',
                    icon: Icons.directions_bus_outlined,
                    label: 'School Bus & Transport',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusTrackingScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/complaint_icon.png',
                    icon: Icons.support_agent_rounded,
                    label: 'Complaints & Feedback',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackComplaintScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/documents_icon.png',
                    icon: Icons.folder_copy_rounded,
                    label: 'Documents & Certificates',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentsScreen())),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/study_notes_icon.png',
                    icon: Icons.menu_book_rounded,
                    label: 'Study Notes & Materials',
                    showDivider: false,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudyMaterialScreen())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // System Preferences & Security
            const SectionHeader(title: 'App Preferences & Support', icon: Icons.settings_outlined),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/bell.png',
                    icon: Icons.notifications_outlined,
                    label: 'Push Notifications',
                    trailing: Switch(
                      value: _notificationsEnabled,
                      activeColor: AppTheme.primary,
                      onChanged: (val) => setState(() => _notificationsEnabled = val),
                    ),
                    onTap: () => setState(() => _notificationsEnabled = !_notificationsEnabled),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/megaphone.png',
                    icon: Icons.tune_rounded,
                    label: 'Alert & Communication Channels',
                    value: 'SMS / WhatsApp / Email',
                    onTap: () => _showCommunicationPrefsSheet(context),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/settings.png',
                    icon: isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    label: 'Dark Appearance Mode',
                    trailing: Switch(
                      value: isDark,
                      activeColor: AppTheme.primary,
                      onChanged: (_) => themeProvider?.toggle(),
                    ),
                    onTap: () => themeProvider?.toggle(),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/bulb.png',
                    icon: Icons.language_outlined,
                    label: 'Language / भाषा',
                    value: _selectedLanguage,
                    onTap: () => _showLanguageDialog(context),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/lock.png',
                    icon: Icons.password_rounded,
                    label: 'Change Account Password',
                    onTap: () => _showChangePasswordDialog(context),
                  ),
                  _SettingsTile(
                    imageAsset: 'assets/icons/3d/lock.png',
                    icon: Icons.security_rounded,
                    label: 'Biometric Security Lock',
                    trailing: Switch(
                      value: _biometricsEnabled,
                      activeColor: AppTheme.primary,
                      onChanged: (val) {
                        setState(() => _biometricsEnabled = val);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(val ? 'Biometric login enabled' : 'Biometric login disabled')),
                        );
                      },
                    ),
                    onTap: () => setState(() => _biometricsEnabled = !_biometricsEnabled),
                  ),
                  _SettingsTile(
                    icon: Icons.help_outline_rounded,
                    label: 'School Helpdesk & Helpline',
                    onTap: () => _showHelpSupportDialog(context),
                  ),
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    label: 'About Nepal School Hub',
                    value: 'v1.0.0 (Pro)',
                    onTap: () => _showAboutDialog(context),
                  ),
                  _SettingsTile(
                    icon: Icons.logout_rounded,
                    label: 'Sign Out Account',
                    color: AppTheme.red,
                    showDivider: false,
                    onTap: () => _showSignOutDialog(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCommunicationPrefsSheet(BuildContext context) async {
    final prefs = await ApiService.getNotificationPreferences();
    if (!context.mounted) return;

    const alertTypes = [
      {
        'key': 'fee_alerts',
        'title': 'Fee Alerts',
        'subtitle': 'Invoices, due reminders & receipts',
        'icon': 'assets/icons/3d/wallet.png',
      },
      {
        'key': 'attendance_alerts',
        'title': 'Attendance Alerts',
        'subtitle': 'Daily check-in, late & absence alerts',
        'icon': 'assets/icons/3d/fluent_clipboard.png',
      },
      {
        'key': 'bus_arrival',
        'title': 'Bus Arrival',
        'subtitle': 'Live pickup & drop-off notifications',
        'icon': 'assets/icons/3d/bus_travel.png',
      },
      {
        'key': 'exam_notices',
        'title': 'Exam Notices',
        'subtitle': 'Exam schedules & published results',
        'icon': 'assets/icons/3d/bulb.png',
      },
    ];

    const channels = [
      {'id': 'push', 'label': 'Push'},
      {'id': 'sms', 'label': 'SMS'},
      {'id': 'whatsapp', 'label': 'WhatsApp'},
      {'id': 'email', 'label': 'Email'},
    ];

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
                      const Expanded(
                        child: Text(
                          'Communication Preferences',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Text(
                    'Choose your preferred channels for each school alert type.',
                    style: TextStyle(fontSize: 12, color: AppTheme.grey),
                  ),
                  const SizedBox(height: 16),
                  ...alertTypes.map((item) {
                    final key = item['key']!;
                    final selected = prefs[key] ?? <String>[];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkSurface : AppTheme.lightBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? AppTheme.darkBorder : AppTheme.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 26,
                                height: 26,
                                child: Image.asset(
                                  item['icon']!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.notifications, size: 20),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['title']!,
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                    ),
                                    Text(
                                      item['subtitle']!,
                                      style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: channels.map((ch) {
                              final chId = ch['id']!;
                              final isOn = selected.contains(chId);
                              return FilterChip(
                                label: Text(
                                  ch['label']!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isOn
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : AppTheme.textPrimary),
                                  ),
                                ),
                                selected: isOn,
                                selectedColor: AppTheme.primary,
                                checkmarkColor: Colors.white,
                                backgroundColor: isDark ? AppTheme.darkCard : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: isOn
                                        ? AppTheme.primary
                                        : (isDark ? AppTheme.darkBorder : AppTheme.border),
                                  ),
                                ),
                                onSelected: (val) {
                                  setSheetState(() {
                                    final list = List<String>.from(prefs[key] ?? []);
                                    if (val) {
                                      if (!list.contains(chId)) list.add(chId);
                                    } else {
                                      list.remove(chId);
                                    }
                                    prefs[key] = list;
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              final ok = await ApiService.updateNotificationPreferences(prefs);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Communication preferences saved!'
                                          : 'Saved locally (server sync failed).',
                                    ),
                                    backgroundColor: ok ? AppTheme.green : AppTheme.orange,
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
                          : const Text('Save Preferences'),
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

  void _showChangePasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final fillColor = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkSurface
        : AppTheme.lightBg;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Change Password', style: TextStyle(fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'New Password (min 8 chars)',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (newCtrl.text.length < 8) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('New password must be at least 8 characters.')),
                );
                return;
              }
              if (newCtrl.text != confirmCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Passwords do not match.')),
                );
                return;
              }
              Navigator.pop(ctx);
              final res = await ApiService.changePassword(currentCtrl.text, newCtrl.text);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res['message'] ?? 'Done'),
                    backgroundColor: res['success'] == true ? AppTheme.green : AppTheme.red,
                  ),
                );
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(
    BuildContext context,
    String currentName,
    String currentEmail,
    String currentPhone,
    String currentAddress,
  ) {
    final nameCtrl = TextEditingController(text: currentName);
    final emailCtrl = TextEditingController(text: currentEmail);
    final phoneCtrl = TextEditingController(text: currentPhone);
    final addressCtrl = TextEditingController(text: currentAddress);
    final fillColor = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkSurface
        : AppTheme.lightBg;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Edit Profile Details', style: TextStyle(fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                decoration: InputDecoration(
                  labelText: 'Address',
                  filled: true,
                  fillColor: fillColor,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await ApiService.updateProfile({
                'name': nameCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'address': addressCtrl.text.trim(),
              });
              if (context.mounted) {
                context.read<ApiProvider>().loadAllData();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Profile information updated successfully!'
                          : 'Could not update profile on server.',
                    ),
                    backgroundColor: ok ? AppTheme.green : AppTheme.red,
                  ),
                );
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final languages = ['English', 'Nepali (नेपाली)', 'Hindi (हिंदी)'];
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Select Language', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: languages.map((lang) {
            return RadioListTile<String>(
              title: Text(lang, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              value: lang.split(' ').first,
              groupValue: _selectedLanguage,
              activeColor: AppTheme.primary,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedLanguage = val);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('App language changed to $val')),
                  );
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showHelpSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('School Helpdesk Support', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.phone, color: AppTheme.primary),
              title: Text('Admin Hotline'),
              subtitle: Text('+977 1-4000000 / 9801234567'),
            ),
            ListTile(
              leading: Icon(Icons.email, color: AppTheme.primary),
              title: Text('Support Email'),
              subtitle: Text('support@nepalschoolhub.com'),
            ),
            ListTile(
              leading: Icon(Icons.language, color: AppTheme.primary),
              title: Text('Web Portal Desk'),
              subtitle: Text('nepalschoolhub.techprocod.com.np'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    final child = context.read<ApiProvider>().selectedChild;
    final schoolTitle = child.schoolName.isNotEmpty ? child.schoolName : 'Nepal School Hub';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: child.schoolLogo.isNotEmpty
                    ? Image.network(
                        child.schoolLogo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, color: AppTheme.primary),
                      )
                    : Image.asset(
                        'assets/icons/icon.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, color: AppTheme.primary),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(schoolTitle, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$schoolTitle Parent App', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 6),
            const Text('Connected to School Management Cloud Backend.', style: TextStyle(fontSize: 12, color: AppTheme.grey)),
            const SizedBox(height: 12),
            Text('Server Endpoint: ${ApiService.baseUrl}', style: const TextStyle(fontSize: 10, color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text('Are you sure you want to sign out from your parent account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ApiService.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red, foregroundColor: Colors.white),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label, value;
  const _ProfileStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.primaryDark)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.grey, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String? imageAsset;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool showDivider;
  final String? value;
  final Widget? trailing;

  const _SettingsTile({
    this.imageAsset,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.showDivider = true,
    this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).textTheme.bodyLarge?.color;
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: ListTile(
            onTap: onTap,
            leading: imageAsset != null
                ? SizedBox(
                    width: 26,
                    height: 26,
                    child: Image.asset(
                      imageAsset!,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => Icon(icon, color: c, size: 22),
                    ),
                  )
                : Icon(icon, color: c, size: 22),
            title: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c)),
            trailing: trailing ?? (value != null
                ? Text(value!, style: const TextStyle(fontSize: 11, color: AppTheme.grey, fontWeight: FontWeight.w700))
                : color == null
                    ? const Icon(Icons.chevron_right, color: AppTheme.grey, size: 18)
                    : null),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          ),
        ),
        if (showDivider) const Divider(height: 1, indent: 56, endIndent: 16),
      ],
    );
  }
}
