import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/user_avatar.dart';
import 'login_screen.dart';
import 'school_settings_screen.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  late TextEditingController _firstNameCtrl;
  late TextEditingController _lastNameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;

  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confPassCtrl = TextEditingController();

  Uint8List? _pickedPhotoBytes;
  String? _pickedPhotoBase64;
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _obscurePasswords = true;
  bool _showPasswordForm = false;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user ?? {};
    final fullName = (user['name'] ?? '').toString().trim();
    final parts = fullName.split(RegExp(r'\s+'));
    final fallbackFirst = parts.isNotEmpty ? parts.first : '';
    final fallbackLast = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    _firstNameCtrl = TextEditingController(text: (user['first_name'] ?? fallbackFirst).toString());
    _lastNameCtrl = TextEditingController(text: (user['last_name'] ?? fallbackLast).toString());
    _phoneCtrl = TextEditingController(text: (user['phone'] ?? '').toString());
    _emailCtrl = TextEditingController(text: (user['email'] ?? '').toString());
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndCropPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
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
              const SizedBox(height: 14),
              Text('Update Profile Photo', style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Crop, rotate, and adjust your photo after selection', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.camera_alt_rounded, color: AppTheme.royalBlue),
                ),
                title: const Text('Take Photo with Camera', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.emeraldLight, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.photo_library_rounded, color: AppTheme.emerald),
                ),
                title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 92);
      if (picked == null) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        maxWidth: 800,
        maxHeight: 800,
        compressQuality: 85,
        compressFormat: ImageCompressFormat.jpg,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop & Rotate Photo',
            toolbarColor: AppTheme.royalBlue,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppTheme.royalBlue,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Crop & Rotate Photo',
            aspectRatioLockEnabled: false,
            resetAspectRatioEnabled: true,
            rotateButtonsHidden: false,
            rotateClockwiseButtonHidden: false,
            aspectRatioPickerButtonHidden: false,
          ),
        ],
      );
      if (cropped == null) return;
      final bytes = await cropped.readAsBytes();
      setState(() {
        _pickedPhotoBytes = bytes;
        _pickedPhotoBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to edit photo: $e'), backgroundColor: AppTheme.crimson),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_firstNameCtrl.text.trim().isEmpty || _lastNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('First name and last name are required.')),
      );
      return;
    }

    setState(() => _savingProfile = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final res = await auth.updateProfile({
      'first_name': _firstNameCtrl.text.trim(),
      'last_name': _lastNameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
      if (_pickedPhotoBase64 != null) 'photo': _pickedPhotoBase64,
    });
    if (!mounted) return;
    setState(() {
      _savingProfile = false;
      if (res.success) {
        _pickedPhotoBytes = null;
        _pickedPhotoBase64 = null;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
      ),
    );
  }

  Future<void> _changePassword() async {
    if (_curPassCtrl.text.isEmpty || _newPassCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter current password and a new password (min 6 chars).')),
      );
      return;
    }
    if (_newPassCtrl.text != _confPassCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New passwords do not match.')),
      );
      return;
    }

    setState(() => _savingPassword = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final res = await auth.changePassword(
      currentPassword: _curPassCtrl.text,
      newPassword: _newPassCtrl.text,
      confirmPassword: _confPassCtrl.text,
    );
    if (!mounted) return;
    setState(() => _savingPassword = false);

    if (res.success) {
      _curPassCtrl.clear();
      _newPassCtrl.clear();
      _confPassCtrl.clear();
      setState(() => _showPasswordForm = false);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
      ),
    );
  }

  void _confirmSignOut(AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Sign Out?', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        content: const Text('Are you sure you want to sign out of the Admin Command Center?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.crimson, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await auth.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    required bool isDark,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      prefixIcon: Icon(icon, size: 18, color: AppTheme.primary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? AppTheme.darkBg : const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roleName = auth.primaryRole.replaceAll('-', ' ').toUpperCase();
    final cardColor = isDark ? AppTheme.darkCard : Colors.white;
    final borderColor = isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            title: Text(
              'Admin Profile',
              style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
                child: Stack(
                  children: [
                    Positioned(
                      right: -40,
                      top: -30,
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -30,
                      bottom: -40,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 38),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: _pickAndCropPhoto,
                                child: Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2.5),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.22),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: _pickedPhotoBytes != null
                                          ? CircleAvatar(
                                              radius: 44,
                                              backgroundImage: MemoryImage(_pickedPhotoBytes!),
                                            )
                                          : UserAvatar(
                                              photoUrl: auth.userPhoto,
                                              name: auth.adminName,
                                              radius: 44,
                                              fontSize: 28,
                                              color: AppTheme.primary,
                                            ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6),
                                        ],
                                      ),
                                      child: const Icon(Icons.crop_rotate_rounded, size: 15, color: AppTheme.primary),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                auth.adminName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.verified_user_rounded, size: 12, color: Colors.white),
                                        const SizedBox(width: 4),
                                        Text(
                                          roleName,
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (resolveMediaUrl(auth.schoolLogo) != null)
                                            UserAvatar(photoUrl: auth.schoolLogo, name: auth.schoolName, radius: 8, fontSize: 8)
                                          else
                                            const Icon(Icons.apartment_rounded, size: 12, color: Colors.white),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              auth.schoolName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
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
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 3-Column Quick Info Strip
                Row(
                  children: [
                    Expanded(
                      child: _statTile(
                        icon: Icons.admin_panel_settings_rounded,
                        color: AppTheme.primary,
                        label: 'Access',
                        value: auth.isSuperOrAdmin ? 'Full' : '${auth.permissions.length} Scopes',
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statTile(
                        icon: Icons.calendar_today_rounded,
                        color: AppTheme.emerald,
                        label: 'Nepali Date',
                        value: NepaliDateHelper.todayBsShort().replaceAll(' BS', ''),
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statTile(
                        icon: Icons.verified_rounded,
                        color: AppTheme.royalBlue,
                        label: 'Account',
                        value: 'Active',
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Personal Information Card
                _sectionLabel('PERSONAL & CONTACT DETAILS'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      if (_pickedPhotoBytes != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.photo_camera_front_rounded, size: 18, color: AppTheme.primary),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'New cropped photo ready to save',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary),
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  _pickedPhotoBytes = null;
                                  _pickedPhotoBase64 = null;
                                }),
                                child: const Text('Discard', style: TextStyle(fontSize: 11.5)),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _firstNameCtrl,
                              decoration: _fieldDecoration(label: 'First Name *', icon: Icons.person_outline_rounded, isDark: isDark),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _lastNameCtrl,
                              decoration: _fieldDecoration(label: 'Last Name *', icon: Icons.badge_outlined, isDark: isDark),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _fieldDecoration(label: 'Phone Number', icon: Icons.phone_outlined, isDark: isDark),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _fieldDecoration(label: 'Email Address', icon: Icons.email_outlined, isDark: isDark),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: _savingProfile
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.save_rounded, size: 18),
                          label: Text(_savingProfile ? 'Saving Changes...' : 'Save Profile Changes', style: const TextStyle(fontWeight: FontWeight.w700)),
                          onPressed: _savingProfile ? null : _saveProfile,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Security & Password Card
                _sectionLabel('SECURITY & PASSWORD'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.lock_reset_rounded, color: AppTheme.amber, size: 20),
                        ),
                        title: const Text('Change Account Password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text('Update your login credentials securely', style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                        trailing: Icon(_showPasswordForm ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                        onTap: () => setState(() => _showPasswordForm = !_showPasswordForm),
                      ),
                      if (_showPasswordForm)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: Column(
                            children: [
                              const Divider(height: 16),
                              TextField(
                                controller: _curPassCtrl,
                                obscureText: _obscurePasswords,
                                decoration: _fieldDecoration(
                                  label: 'Current Password',
                                  icon: Icons.lock_outline_rounded,
                                  isDark: isDark,
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscurePasswords ? Icons.visibility_off : Icons.visibility, size: 18),
                                    onPressed: () => setState(() => _obscurePasswords = !_obscurePasswords),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _newPassCtrl,
                                obscureText: _obscurePasswords,
                                decoration: _fieldDecoration(label: 'New Password (min 6 chars)', icon: Icons.vpn_key_outlined, isDark: isDark),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _confPassCtrl,
                                obscureText: _obscurePasswords,
                                decoration: _fieldDecoration(label: 'Confirm New Password', icon: Icons.check_circle_outline, isDark: isDark),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primary,
                                    side: const BorderSide(color: AppTheme.primary),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  icon: _savingPassword
                                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Icon(Icons.security_rounded, size: 18),
                                  label: Text(_savingPassword ? 'Updating...' : 'Update Password', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  onPressed: _savingPassword ? null : _changePassword,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Preferences & Institution
                _sectionLabel('PREFERENCES & INSTITUTION'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.purple.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(theme.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: AppTheme.purple, size: 20),
                        ),
                        title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text(theme.isDark ? 'Dark theme enabled' : 'Light theme enabled', style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                        value: theme.isDark,
                        onChanged: (_) => theme.toggle(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.royalBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.settings_suggest_rounded, color: AppTheme.royalBlue, size: 20),
                        ),
                        title: const Text('School Settings & QR Branding', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text('Logo, address, payment QR & academic year', style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.grey),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolSettingsScreen())),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Sign Out Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.crimson,
                      backgroundColor: AppTheme.crimson.withValues(alpha: 0.06),
                      side: BorderSide(color: AppTheme.crimson.withValues(alpha: 0.3)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out of Command Center', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    onPressed: () => _confirmSignOut(auth),
                  ),
                ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppTheme.grey,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _statTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(fontSize: 12.5, fontWeight: FontWeight.w800, color: isDark ? Colors.white : AppTheme.dark),
          ),
          const SizedBox(height: 1),
          Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}
