import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final notifications = api.notifications;

    final categories = ['All', 'bus', 'grade', 'fee', 'exam', 'general'];
    final filtered = notifications.where((n) {
      if (_selectedFilter == 'All') return true;
      return n.type.toLowerCase() == _selectedFilter.toLowerCase();
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications & Alerts'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        actions: [
          TextButton(
            onPressed: () async {
              await api.markAllNotificationsRead();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All notifications marked as read.')),
                );
              }
            },
            child: const Text('Mark all read', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: categories.map((cat) {
                final isSel = cat == _selectedFilter;
                String label = cat.toUpperCase();
                if (cat == 'bus') label = 'TRANSPORT';
                if (cat == 'grade') label = 'ACADEMICS';
                if (cat == 'fee') label = 'FEES';
                if (cat == 'exam') label = 'EXAMS';

                return GestureDetector(
                  onTap: () => setState(() => _selectedFilter = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel ? AppTheme.primary : (isDark ? AppTheme.darkCard : Colors.white),
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                      border: Border.all(
                        color: isSel ? AppTheme.primary : (isDark ? AppTheme.darkBorder : const Color(0xFFE5E9F0)),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isSel ? Colors.white : (isDark ? Colors.white70 : AppTheme.dark),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.notifications_none_rounded,
                    title: 'No alerts in this category',
                    subtitle: 'New notices and school push updates will appear here.',
                  )
                : RefreshIndicator(
                    onRefresh: () => api.loadAllData(),
                    color: AppTheme.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      itemCount: filtered.length,
                      itemBuilder: (context, idx) {
                        final notif = filtered[idx];
                        return Dismissible(
                          key: ValueKey('${notif.id ?? idx}_${notif.title}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.only(right: 20),
                            alignment: Alignment.centerRight,
                            decoration: BoxDecoration(
                              color: AppTheme.red.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(AppTheme.radiusOuter),
                            ),
                            child: const Icon(Icons.delete_outline_rounded, color: AppTheme.red),
                          ),
                          onDismissed: (_) => api.dismissNotification(notif.id),
                          child: _NotificationCard(
                            notification: notif,
                            onTap: () => api.markNotificationRead(notif.id),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  const _NotificationCard({required this.notification, required this.onTap});

  String get _image3d {
    switch (notification.type.toLowerCase()) {
      case 'grade':
        return 'assets/icons/3d/leaderboard.png';
      case 'bus':
        return 'assets/icons/3d/bus_travel.png';
      case 'fee':
        return 'assets/icons/3d/wallet.png';
      case 'exam':
        return 'assets/icons/3d/bulb.png';
      default:
        return 'assets/icons/3d/megaphone.png';
    }
  }

  IconData get _icon {
    switch (notification.type.toLowerCase()) {
      case 'grade':
        return Icons.bar_chart_rounded;
      case 'bus':
        return Icons.directions_bus_rounded;
      case 'fee':
        return Icons.account_balance_wallet_rounded;
      case 'exam':
        return Icons.quiz_rounded;
      default:
        return Icons.campaign_rounded;
    }
  }

  Color get _color {
    switch (notification.type.toLowerCase()) {
      case 'grade':
        return AppTheme.blue;
      case 'bus':
        return AppTheme.teal;
      case 'fee':
        return AppTheme.orange;
      case 'exam':
        return AppTheme.purple;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        border: !notification.isRead ? Border.all(color: _color.withValues(alpha: 0.4), width: 1.5) : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: _color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Image.asset(
                _image3d,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => Icon(_icon, color: _color, size: 22),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: notification.isRead ? FontWeight.w700 : FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
                        ),
                      Text(notification.time, style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: TextStyle(
                      fontSize: 12,
                      color: notification.isRead
                          ? AppTheme.grey
                          : (isDark ? Colors.white70 : AppTheme.dark),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Student: ${notification.childName}',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _color),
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
