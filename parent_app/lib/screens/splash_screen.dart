import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/school_config.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _schoolName = SchoolConfig.appName;
  String _schoolLogoUrl = '';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final cached = await ApiService.getCachedSchoolBranding();
    if (mounted) {
      setState(() {
        if ((cached['name'] ?? '').isNotEmpty) _schoolName = cached['name']!;
        if ((cached['logo_url'] ?? '').isNotEmpty) _schoolLogoUrl = cached['logo_url']!;
      });
    }

    await Future.wait([
      Future.delayed(const Duration(milliseconds: 1400)),
      ApiService.fetchSchoolBranding().then((fresh) {
        if (mounted && fresh != null) {
          setState(() {
            if ((fresh['name'] ?? '').isNotEmpty) _schoolName = fresh['name']!;
            if ((fresh['logo_url'] ?? '').isNotEmpty) _schoolLogoUrl = fresh['logo_url']!;
          });
        }
      }).catchError((_) {}),
    ]);

    if (!mounted) return;
    final isLoggedIn = ApiService.token != null && ApiService.token!.isNotEmpty;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => isLoggedIn ? const MainShell() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.16), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: _schoolLogoUrl.isNotEmpty
                        ? Image.network(
                            _schoolLogoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                              SchoolConfig.logoAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, size: 52, color: AppTheme.primary),
                            ),
                          )
                        : Image.asset(
                            SchoolConfig.logoAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, size: 52, color: AppTheme.primary),
                          ),
                  ),
                ).animate().scale(duration: 450.ms, curve: Curves.easeOutBack),
                const SizedBox(height: 24),
                Text(
                  _schoolName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppTheme.textPrimary,
                  ),
                ).animate().fadeIn(delay: 150.ms, duration: 350.ms),
                const SizedBox(height: 6),
                const Text(
                  'Parent & Guardian Portal',
                  style: TextStyle(fontSize: 13, color: AppTheme.grey, fontWeight: FontWeight.w600),
                ).animate().fadeIn(delay: 250.ms, duration: 350.ms),
                const SizedBox(height: 36),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
