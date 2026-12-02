import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/api_provider.dart';
import '../services/fcm_service.dart';
import 'home_screen.dart';
import 'children_screen.dart';
import 'chat_screen.dart';
import 'fees_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  StreamSubscription<RemoteMessage>? _fcmSub;

  @override
  void initState() {
    super.initState();
    FcmService.syncTokenWithBackend();
    _fcmSub = FcmService.onForegroundMessage.listen((msg) {
      if (!mounted) return;
      context.read<ApiProvider>().loadAllData();
      final title = msg.notification?.title ?? 'School Alert';
      final body = msg.notification?.body ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              if (body.isNotEmpty) Text(body, style: const TextStyle(fontSize: 12)),
            ],
          ),
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  void dispose() {
    _fcmSub?.cancel();
    super.dispose();
  }

  final List<Widget> _screens = const [
    HomeScreen(),
    ChildrenScreen(),
    ChatListScreen(),
    FeesScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final pendingFees = api.fees.where((f) => f.status.toLowerCase() == 'pending').length;
    final unreadMsgs = api.conversations.fold<int>(0, (sum, c) => sum + c.unreadCount);

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                imageAsset: 'assets/icons/3d/nav_home.png',
                fallbackIcon: Icons.grid_view_rounded,
                label: 'Home',
                index: 0,
                current: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
              ),
              _NavItem(
                imageAsset: 'assets/icons/3d/student_nav_icon.png',
                fallbackIcon: Icons.school_rounded,
                label: 'Student',
                index: 1,
                current: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
              ),
              _NavItem(
                imageAsset: 'assets/icons/3d/chat_bubble.png',
                fallbackIcon: Icons.chat_bubble_rounded,
                label: 'Chat',
                index: 2,
                current: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
                badge: unreadMsgs > 0 ? unreadMsgs : null,
              ),
              _NavItem(
                imageAsset: 'assets/icons/3d/wallet.png',
                fallbackIcon: Icons.account_balance_wallet_rounded,
                label: 'Fees',
                index: 3,
                current: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
                badge: pendingFees > 0 ? pendingFees : null,
              ),
              _NavItem(
                imageAsset: 'assets/icons/3d/profile_nav_icon.png',
                fallbackIcon: Icons.person_rounded,
                label: 'Profile',
                index: 4,
                current: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String imageAsset;
  final IconData fallbackIcon;
  final String label;
  final int index, current;
  final ValueChanged<int> onTap;
  final int? badge;

  const _NavItem({
    required this.imageAsset,
    required this.fallbackIcon,
    required this.label,
    required this.index,
    required this.current,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = index == current;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSelected) {
      return GestureDetector(
        onTap: () => onTap(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Icon(fallbackIcon, color: Colors.white, size: 18),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Opacity(
              opacity: isDark ? 0.72 : 0.78,
              child: SizedBox(
                width: 26,
                height: 26,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Icon(fallbackIcon, color: AppTheme.grey, size: 22),
                ),
              ),
            ),
          ),
          if (badge != null && badge! > 0)
            Positioned(
              right: 4,
              top: 2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Center(
                  child: Text(
                    badge! > 9 ? '9+' : '$badge',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
