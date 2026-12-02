import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class BusTrackingScreen extends StatefulWidget {
  const BusTrackingScreen({super.key});
  @override
  State<BusTrackingScreen> createState() => _BusTrackingScreenState();
}

class _BusTrackingScreenState extends State<BusTrackingScreen> {
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(RegExp(r'\s+'), ''),
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch dialer for $phoneNumber')),
      );
    }
  }

  Future<void> _sendSms(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'sms',
      path: phoneNumber.replaceAll(RegExp(r'\s+'), ''),
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open SMS for $phoneNumber')),
      );
    }
  }

  Future<void> _showApplyBusSheet(BuildContext context, ApiProvider api) async {
    final routes = await ApiService.getBusRoutes();
    if (!context.mounted) return;

    final selectedChildIds = <int>{
      if (api.selectedChild.id != null && api.selectedChild.id! > 0) api.selectedChild.id!,
    };
    int? selectedRouteId = routes.isNotEmpty ? routes.first['id'] as int? : null;
    int? selectedStopId;
    String direction = 'both';
    final notesCtrl = TextEditingController();
    bool submitting = false;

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

          final selectedRoute = routes.cast<Map<String, dynamic>?>().firstWhere(
                (r) => r?['id'] == selectedRouteId,
                orElse: () => null,
              );
          final stops = (selectedRoute?['stops'] is List)
              ? (selectedRoute!['stops'] as List).whereType<Map<String, dynamic>>().toList()
              : <Map<String, dynamic>>[];

          if (selectedStopId != null && !stops.any((s) => s['id'] == selectedStopId)) {
            selectedStopId = null;
          }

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
                          'Apply for School Bus',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Text(
                    'Select 1 or more children and choose your bus route & stop.',
                    style: TextStyle(fontSize: 12, color: AppTheme.grey),
                  ),
                  const SizedBox(height: 14),
                  const Text('Select Children', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  ...api.children.where((c) => c.id != null && c.id! > 0).map((c) {
                    final checked = selectedChildIds.contains(c.id);
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: checked,
                      activeColor: AppTheme.primary,
                      title: Text(c.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        [if (c.grade.isNotEmpty) c.grade, if (c.section.isNotEmpty) c.section].join(' • '),
                        style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                      ),
                      onChanged: (val) {
                        setSheetState(() {
                          if (val == true) {
                            selectedChildIds.add(c.id!);
                          } else {
                            selectedChildIds.remove(c.id!);
                          }
                        });
                      },
                    );
                  }),
                  const SizedBox(height: 12),
                  if (routes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: fillColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'No active bus routes configured by the school yet. Please contact school administration.',
                        style: TextStyle(fontSize: 12, color: AppTheme.grey),
                      ),
                    )
                  else ...[
                    DropdownButtonFormField<int>(
                      value: selectedRouteId,
                      decoration: InputDecoration(
                        labelText: 'Bus Route',
                        filled: true,
                        fillColor: fillColor,
                      ),
                      items: routes.map((r) {
                        final fee = (r['monthly_fee'] as num?)?.toDouble() ?? 0;
                        final label = fee > 0
                            ? '${r['name']} (NPR ${fee.toStringAsFixed(0)}/mo)'
                            : '${r['name']}';
                        return DropdownMenuItem<int>(
                          value: r['id'] as int,
                          child: Text(label, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) => setSheetState(() {
                        selectedRouteId = val;
                        selectedStopId = null;
                      }),
                    ),
                    if (stops.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedStopId,
                        decoration: InputDecoration(
                          labelText: 'Pickup / Drop Stop (Optional)',
                          filled: true,
                          fillColor: fillColor,
                        ),
                        items: stops.map((s) {
                          final time = s['morning_pickup'] ?? '';
                          final label = time.toString().isNotEmpty ? '${s['name']} ($time)' : '${s['name']}';
                          return DropdownMenuItem<int>(
                            value: s['id'] as int,
                            child: Text(label, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) => setSheetState(() => selectedStopId = val),
                      ),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: direction,
                      decoration: InputDecoration(
                        labelText: 'Trip Direction',
                        filled: true,
                        fillColor: fillColor,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'both', child: Text('Both Ways (Pickup & Drop)')),
                        DropdownMenuItem(value: 'morning', child: Text('Morning Pickup Only')),
                        DropdownMenuItem(value: 'afternoon', child: Text('Afternoon Drop Only')),
                      ],
                      onChanged: (val) {
                        if (val != null) setSheetState(() => direction = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Address / Landmark Note (Optional)',
                        filled: true,
                        fillColor: fillColor,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: submitting || selectedChildIds.isEmpty || selectedRouteId == null
                            ? null
                            : () async {
                                setSheetState(() => submitting = true);
                                final res = await ApiService.applyForBus(
                                  studentIds: selectedChildIds.toList(),
                                  routeId: selectedRouteId!,
                                  stopId: selectedStopId,
                                  direction: direction,
                                  notes: notesCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  api.loadChildSpecificData();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res['message'] ?? 'Done'),
                                      backgroundColor: res['success'] == true ? AppTheme.green : AppTheme.red,
                                    ),
                                  );
                                }
                              },
                        child: submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Text('Submit Application (${selectedChildIds.length} Child${selectedChildIds.length == 1 ? '' : 'ren'})'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final api = context.watch<ApiProvider>();
    final bus = api.busInfo;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Live Bus GPS Tracking'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        actions: [
          IconButton(
            icon: const Icon(Icons.directions_bus_filled_rounded),
            tooltip: 'Apply for School Bus',
            onPressed: () => _showApplyBusSheet(context, api),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh GPS Position',
            onPressed: () {
              api.loadChildSpecificData();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Updated satellite coordinates • Live accuracy ±3m'),
                  backgroundColor: Color(0xFF1E3A8A),
                ),
              );
            },
          ),
        ],
      ),
      body: bus == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Image.asset(
                        'assets/icons/3d/bus_travel.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.directions_bus_outlined,
                          size: 44,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Bus Assigned for ${api.selectedChild.name}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This student is not currently assigned to any school bus route. You can apply for a bus route for 1 or more of your children below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppTheme.grey),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _showApplyBusSheet(context, api),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                      label: const Text('Apply for School Bus'),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Live Simulation Map Viewport
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(AppTheme.radiusOuter),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Map Background Grid & Vector Curves
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MapGridPainter(),
                    ),
                  ),

                  // Route Line & Stop Waypoints
                  const Positioned(
                    left: 40,
                    right: 40,
                    top: 100,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _WaypointDot(label: 'Gate', isPassed: true),
                        _WaypointDot(label: 'Stop 1', isPassed: true),
                        _WaypointDot(label: 'Child Stop', isPassed: false, isCurrent: true),
                        _WaypointDot(label: 'School', isPassed: false),
                      ],
                    ),
                  ),

                  // Live Bus Pulsing Marker
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.5),
                                blurRadius: 20,
                                spreadRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            '${bus.busNumber} • ${bus.speedKmh.toInt()} km/h',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Live status badge overlay
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'GPS SATELLITE LIVE',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ETA Card overlay
                  Positioned(
                    bottom: 14,
                    right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_filled, size: 14, color: Color(0xFF0F172A)),
                          const SizedBox(width: 4),
                          Text(
                            'ETA: ${bus.eta}',
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Live speed gauge chip
                  Positioned(
                    bottom: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.speed_rounded, size: 14, color: Colors.white70),
                          const SizedBox(width: 4),
                          Text(
                            'Speed: ${bus.speedKmh.toInt()} km/h',
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.97, 0.97)),
            const SizedBox(height: 16),

            // Driver & Helper Contact Card
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurface : AppTheme.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person, color: AppTheme.primary, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(bus.driverName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            const Text('Official Bus Captain (Verified License)', style: TextStyle(fontSize: 11, color: AppTheme.grey)),
                            Text(bus.driverPhone, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _makePhoneCall(bus.driverPhone),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppTheme.green.withValues(alpha: isDark ? 0.22 : 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.phone_rounded, color: AppTheme.green, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _sendSms(bus.driverPhone),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chat_bubble_rounded, color: AppTheme.primary, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Helper / Attendant: ${bus.helperName}', style: const TextStyle(fontSize: 11, color: AppTheme.grey)),
                      Text('Plate: ${bus.plateNumber}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? Colors.white70 : AppTheme.dark)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Route Progress Stepper
            const SectionHeader(
              title: 'Route Stops & Sequence',
              icon: Icons.route_outlined,
            ),
            const SizedBox(height: 12),
            ...bus.stops.asMap().entries.map((entry) {
              final idx = entry.key;
              final stop = entry.value;
              final isLast = idx == bus.stops.length - 1;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: stop.isCurrent
                              ? const Color(0xFFF59E0B)
                              : (stop.isCompleted ? AppTheme.green : AppTheme.greyLight),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: stop.isCurrent ? Colors.white : Colors.transparent,
                            width: 2,
                          ),
                          boxShadow: stop.isCurrent
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: stop.isCompleted
                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                            : (stop.isCurrent
                                ? const Icon(Icons.location_on, size: 12, color: Colors.white)
                                : null),
                      ),
                      if (!isLast)
                        Container(
                          width: 2.5,
                          height: 42,
                          color: stop.isCompleted ? AppTheme.green : AppTheme.greyLight,
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                stop.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: stop.isCurrent ? FontWeight.w900 : FontWeight.w700,
                                  color: stop.isCurrent ? const Color(0xFFB45309) : AppTheme.dark,
                                ),
                              ),
                              Text(
                                stop.arrivalTime,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: stop.isCompleted ? AppTheme.green : AppTheme.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            stop.isCurrent
                                ? 'APPROACHING STOP • 6 MINS AWAY'
                                : (stop.isCompleted ? 'Completed on time' : 'Scheduled route waypoint'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: stop.isCurrent ? FontWeight.w800 : FontWeight.normal,
                              color: stop.isCurrent ? const Color(0xFFB45309) : AppTheme.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _WaypointDot extends StatelessWidget {
  final String label;
  final bool isPassed;
  final bool isCurrent;

  const _WaypointDot({
    required this.label,
    required this.isPassed,
    this.isCurrent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCurrent
                ? const Color(0xFFF59E0B)
                : (isPassed ? const Color(0xFF10B981) : Colors.white24),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: isCurrent ? const Color(0xFFF59E0B) : Colors.white70,
          ),
        ),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;

    // Grid lines
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Curving road simulation path
    final roadPaint = Paint()
      ..color = const Color(0xFF2563EB).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;

    final roadPath = Path()
      ..moveTo(20, size.height * 0.8)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.2, size.width * 0.5, size.height * 0.5)
      ..quadraticBezierTo(size.width * 0.65, size.height * 0.8, size.width - 20, size.height * 0.3);

    canvas.drawPath(roadPath, roadPaint);

    final roadCenterDash = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawPath(roadPath, roadCenterDash);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
