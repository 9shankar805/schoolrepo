import 'package:flutter/material.dart';
import '../utils/nepali_date_helper.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});
  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiProvider>();
    final leaves = api.leaveRequests;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Applications'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // New Leave Application Hero Action Card
            AppCard(
              padding: const EdgeInsets.all(16),
              color: AppTheme.primaryLight,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppTheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_calendar_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Apply for Student Leave', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.primaryDark)),
                        Text('Submit medical or urgent absence notice', style: TextStyle(fontSize: 11, color: AppTheme.primaryDark)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _showApplyLeaveSheet(context),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    child: const Text('Apply', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const SectionHeader(title: 'Leave Application History', icon: Icons.history_rounded),
            const SizedBox(height: 12),
            if (leaves.isEmpty)
              const EmptyStateWidget(
                icon: Icons.event_busy_outlined,
                title: 'No leave applications submitted',
                subtitle: 'Tap the Apply button above to submit an absence request.',
              )
            else
              ...leaves.map((l) => _LeaveCard(leave: l)),
          ],
        ),
      ),
    );
  }

  void _showApplyLeaveSheet(BuildContext context) {
    String selectedType = 'Sick / Medical Leave';
    String startDate = '2026-10-05';
    String endDate = '2026-10-06';
    final reasonCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Student Leave Request', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Leave Type / Category:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.lightBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'Sick / Medical Leave', child: Text('Sick / Medical Leave')),
                      DropdownMenuItem(value: 'Urgent Family Function', child: Text('Urgent Family Function')),
                      DropdownMenuItem(value: 'Religious & Festival Leave', child: Text('Religious & Festival Leave')),
                      DropdownMenuItem(value: 'Other Reason', child: Text('Other Reason')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedType = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 60)),
                        );
                        if (picked != null) {
                          setSheetState(() {
                            startDate = picked.toIso8601String().split('T').first;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppTheme.lightBg, borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.calendar_today, size: 12, color: AppTheme.grey),
                                SizedBox(width: 4),
                                Text('Start Date', style: TextStyle(fontSize: 10, color: AppTheme.grey, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(startDate, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now().add(const Duration(days: 2)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 60)),
                        );
                        if (picked != null) {
                          setSheetState(() {
                            endDate = picked.toIso8601String().split('T').first;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppTheme.lightBg, borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.event, size: 12, color: AppTheme.grey),
                                SizedBox(width: 4),
                                Text('End Date', style: TextStyle(fontSize: 10, color: AppTheme.grey, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(endDate, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Reason for absence & Doctor remarks',
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightBg,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    final api = context.read<ApiProvider>();
                    final messenger = ScaffoldMessenger.of(context);
                    final childId = api.selectedChild.id ?? 0;
                    if (childId <= 0) {
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('No student selected. Please select a student first.'),
                          backgroundColor: AppTheme.red,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    final ok = await ApiService.submitLeaveRequest({
                      'child_id': childId,
                      'leave_type': selectedType,
                      'from_date': startDate,
                      'to_date': endDate,
                      'reason': reasonCtrl.text.trim().isNotEmpty
                          ? reasonCtrl.text.trim()
                          : 'Medical consultation rest.',
                    });
                    if (mounted) {
                      if (ok) {
                        await api.loadChildSpecificData();
                      }
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Leave application submitted to School Principal & Class Teacher!'
                                : 'Failed to submit leave application. Please try again.',
                          ),
                          backgroundColor: ok ? AppTheme.green : AppTheme.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Submit Application'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  final LeaveRequestItem leave;
  const _LeaveCard({required this.leave});

  @override
  Widget build(BuildContext context) {
    final isApproved = leave.status.toLowerCase() == 'approved';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    leave.leaveType,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.primary),
                  ),
                ),
                StatusBadge(
                  label: isApproved ? 'APPROVED' : 'UNDER REVIEW',
                  color: isApproved ? AppTheme.green : AppTheme.orange,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(leave.reason, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Duration: ${NepaliDateHelper.toBs(leave.startDate, short: true)} to ${NepaliDateHelper.toBs(leave.endDate, short: true)} (${leave.totalDays} Days)', style: const TextStyle(fontSize: 11, color: AppTheme.grey, fontWeight: FontWeight.w600)),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Sanctioned By: ${leave.approvedBy}', style: const TextStyle(fontSize: 10, color: AppTheme.grey, fontWeight: FontWeight.w600)),
                Text('Applied: ${NepaliDateHelper.toBs(leave.appliedDate)}', style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
