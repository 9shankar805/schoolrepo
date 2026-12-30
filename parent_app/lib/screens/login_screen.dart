import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/school_config.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../providers/api_provider.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  bool _usePhoneDob = true;
  bool _obscure = true;
  bool _loading = false;
  bool _rememberMe = true;
  String? _errorMessage;
  String _schoolName = SchoolConfig.appName;
  String _schoolLogoUrl = '';

  @override
  void initState() {
    super.initState();
    _loadSavedPreferences();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _dobCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPreferences() async {
    try {
      final branding = await ApiService.getCachedSchoolBranding();
      if (mounted) {
        setState(() {
          if ((branding['name'] ?? '').isNotEmpty) _schoolName = branding['name']!;
          if ((branding['logo_url'] ?? '').isNotEmpty) _schoolLogoUrl = branding['logo_url']!;
        });
      }
      final prefs = await SharedPreferences.getInstance();
      final savedPhone = prefs.getString('saved_parent_login_phone');
      final savedEmail = prefs.getString('saved_parent_login_email');
      final remember = prefs.getBool('remember_parent_login') ?? true;
      setState(() {
        _rememberMe = remember;
        if (savedPhone != null && savedPhone.isNotEmpty) {
          _phoneCtrl.text = savedPhone;
        }
        if (savedEmail != null && savedEmail.isNotEmpty) {
          _emailCtrl.text = savedEmail;
        }
      });
    } catch (_) {}
  }

  Future<void> _savePreferences() async {
    try {
      final branding = await ApiService.getCachedSchoolBranding();
      if (mounted) {
        setState(() {
          if ((branding['name'] ?? '').isNotEmpty) _schoolName = branding['name']!;
          if ((branding['logo_url'] ?? '').isNotEmpty) _schoolLogoUrl = branding['logo_url']!;
        });
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_parent_login', _rememberMe);
      if (_rememberMe) {
        if (_usePhoneDob) {
          await prefs.setString('saved_parent_login_phone', _phoneCtrl.text.trim());
        } else {
          await prefs.setString('saved_parent_login_email', _emailCtrl.text.trim());
        }
      } else {
        await prefs.remove('saved_parent_login_phone');
        await prefs.remove('saved_parent_login_email');
      }
    } catch (_) {}
  }

  String _normalizeDobToAd(String input) {
    final m = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(input.trim());
    if (m != null) {
      final y = int.tryParse(m.group(1)!);
      final mo = int.tryParse(m.group(2)!);
      final d = int.tryParse(m.group(3)!);
      if (y != null && mo != null && d != null && y >= 2050 && y <= 2099) {
        try {
          final ad = NepaliDateTime(y, mo, d).toDateTime();
          return '${ad.year}-${ad.month.toString().padLeft(2, '0')}-${ad.day.toString().padLeft(2, '0')}';
        } catch (_) {}
      }
      if (y != null && mo != null && d != null) {
        return '$y-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      }
    }
    return input.trim();
  }

  void _login() async {
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final dob = _dobCtrl.text.trim();

    setState(() => _errorMessage = null);

    if (_usePhoneDob) {
      if (phone.isEmpty) {
        setState(() => _errorMessage = 'Please enter your registered parent mobile number.');
        return;
      }
      if (dob.isEmpty) {
        setState(() => _errorMessage = "Please enter or select your child's Date of Birth (YYYY-MM-DD).");
        return;
      }
    } else {
      if (email.isEmpty) {
        setState(() => _errorMessage = 'Please enter your registered parent email or phone number.');
        return;
      }
      if (pass.isEmpty) {
        setState(() => _errorMessage = 'Please enter your account password.');
        return;
      }
    }

    setState(() => _loading = true);

    final result = _usePhoneDob
        ? await ApiService.loginWithPhoneAndDob(phone, _normalizeDobToAd(dob))
        : await ApiService.login(email, pass);

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      await _savePreferences();
      if (!mounted) return;

      context.read<ApiProvider>().loadAllData();

      final welcomeMsg = result['data']?['user']?['name'] != null
          ? 'Welcome back, ${result['data']['user']['name']}!'
          : 'Welcome back to Nepal School Hub!';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(welcomeMsg)),
            ],
          ),
          backgroundColor: AppTheme.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Authentication failed. Please check your credentials.';
      });
    }
  }

  void _showForgotPasswordSheet(BuildContext context) {
    final resetCtrl = TextEditingController(text: _emailCtrl.text);
    bool resetLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Reset Password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your registered parent email address. We will send a secure password reset link with instructions.',
                style: TextStyle(fontSize: 12, color: AppTheme.grey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: resetCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Registered Parent Email',
                  prefixIcon: const Icon(Icons.email_outlined, color: AppTheme.grey),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightBg,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: resetLoading
                      ? null
                      : () async {
                          final email = resetCtrl.text.trim();
                          if (email.isEmpty) return;
                          setSheetState(() => resetLoading = true);
                          final success = await ApiService.forgotPassword(email);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success
                                    ? 'Password reset link sent to $email!'
                                    : 'Unable to send reset instructions. Please check the email address.'),
                                backgroundColor: success ? AppTheme.green : AppTheme.orange,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  child: resetLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Send Reset Instructions'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // App Logo & Branding
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(21),
                    child: _schoolLogoUrl.isNotEmpty
                        ? Image.network(
                            _schoolLogoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                              SchoolConfig.logoAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: AppTheme.primary,
                                child: const Icon(Icons.family_restroom_rounded, size: 44, color: Colors.white),
                              ),
                            ),
                          )
                        : Image.asset(
                            SchoolConfig.logoAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppTheme.primary,
                              child: const Icon(Icons.family_restroom_rounded, size: 44, color: Colors.white),
                            ),
                          ),
                  ),
                ),
              ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
              const SizedBox(height: 20),

              Center(
                child: Column(
                  children: [
                    Text(
                      _schoolName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppTheme.dark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Parent & Guardian Portal',
                      style: TextStyle(fontSize: 13, color: AppTheme.grey, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Error banner if any
              if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.redLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.red.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppTheme.red, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(fontSize: 12, color: AppTheme.red, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close, size: 16, color: AppTheme.red),
                        onPressed: () => setState(() => _errorMessage = null),
                      ),
                    ],
                  ),
                ).animate().shake(duration: 400.ms),

              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkCard
                      : const Color(0xFFEFF2F7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _usePhoneDob = true;
                          _errorMessage = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _usePhoneDob ? AppTheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            'Mobile + Child DOB',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: _usePhoneDob ? Colors.white : AppTheme.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _usePhoneDob = false;
                          _errorMessage = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_usePhoneDob ? AppTheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            'Password Login',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: !_usePhoneDob ? Colors.white : AppTheme.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (_usePhoneDob) ...[
                _buildField(
                  'Registered Parent Mobile Number',
                  _phoneCtrl,
                  Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  hint: 'e.g. 9819993261',
                ),
                const SizedBox(height: 16),
                _buildField(
                  "Any Child's Date of Birth (AD or BS)",
                  _dobCtrl,
                  Icons.cake_outlined,
                  keyboardType: TextInputType.datetime,
                  hint: 'YYYY-MM-DD (any 1 child)',
                  suffix: IconButton(
                    icon: const Icon(Icons.calendar_month_rounded, color: AppTheme.primary, size: 20),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.tryParse(_dobCtrl.text.trim()) ?? DateTime(2016, 1, 1),
                        firstDate: DateTime(1995),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() {
                          _dobCtrl.text =
                              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                  ),
                ),
              ] else ...[
                _buildField(
                  'Parent Email or Phone',
                  _emailCtrl,
                  Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  hint: 'Enter your registered email or phone',
                ),
                const SizedBox(height: 16),
                _buildField(
                  'Password',
                  _passCtrl,
                  Icons.lock_outline,
                  obscure: _obscure,
                  hint: 'Enter your password',
                  suffix: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppTheme.grey, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _rememberMe = !_rememberMe),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _rememberMe ? AppTheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _rememberMe ? AppTheme.primary : AppTheme.grey.withValues(alpha: 0.4),
                              width: 2,
                            ),
                          ),
                          child: _rememberMe ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 8),
                        const Text('Remember me', style: TextStyle(fontSize: 13, color: AppTheme.grey, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _showForgotPasswordSheet(context),
                    child: const Text('Forgot Password?', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.login_rounded, size: 20, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Sign In to Guardian Portal', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 28),

              const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Need parent account activation? ", style: TextStyle(color: AppTheme.grey, fontSize: 12)),
                    Text('Contact School Admin', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    IconData icon, {
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dark)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          obscureText: obscure,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppTheme.grey, fontSize: 13),
            prefixIcon: Icon(icon, color: AppTheme.grey, size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppTheme.grey.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
