import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class FeedbackComplaintScreen extends StatefulWidget {
  final int initialTab; // 0 = Complaints, 1 = Feedback
  const FeedbackComplaintScreen({super.key, this.initialTab = 0});

  @override
  State<FeedbackComplaintScreen> createState() => _FeedbackComplaintScreenState();
}

class _FeedbackComplaintScreenState extends State<FeedbackComplaintScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ApiService.getFeedbackComplaints();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  void _openSubmitSheet(BuildContext context, {required bool isComplaint}) {
    final api = context.read<ApiProvider>();
    final children = api.children.where((c) => c.id != null && c.id! > 0).toList();
    int? selectedStudentId = api.selectedChild.id != null && api.selectedChild.id! > 0
        ? api.selectedChild.id
        : (children.isNotEmpty ? children.first.id : null);

    final categories = isComplaint
        ? ['Academics', 'Transport / Bus', 'Fees & Billing', 'Discipline', 'Facilities', 'Other']
        : ['Teaching Quality', 'School Facilities', 'Transport Service', 'Communication', 'Overall Experience'];

    String category = categories.first;
    final subjectCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    int rating = 5;
    bool anonymous = false;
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
                      Text(
                        isComplaint ? 'Submit Complaint Ticket' : 'Share School Feedback',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (children.isNotEmpty) ...[
                    DropdownButtonFormField<int?>(
                      value: selectedStudentId,
                      decoration: InputDecoration(
                        labelText: 'Related Student (Optional)',
                        filled: true,
                        fillColor: fillColor,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('General / All Children')),
                        ...children.map((c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text(c.name),
                            )),
                      ],
                      onChanged: (val) => setSheetState(() => selectedStudentId = val),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      filled: true,
                      fillColor: fillColor,
                    ),
                    items: categories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  if (!isComplaint) ...[
                    const SizedBox(height: 14),
                    const Text('Rating', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(5, (i) {
                        final starVal = i + 1;
                        return IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 38),
                          icon: Icon(
                            starVal <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppTheme.amber,
                            size: 32,
                          ),
                          onPressed: () => setSheetState(() => rating = starVal),
                        );
                      }),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: subjectCtrl,
                    decoration: InputDecoration(
                      labelText: isComplaint ? 'Complaint Subject' : 'Feedback Title',
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: isComplaint ? 'Describe the issue in detail' : 'Write your suggestions or appreciation',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: fillColor,
                    ),
                  ),
                  if (!isComplaint) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Submit Anonymously', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      value: anonymous,
                      activeColor: AppTheme.primary,
                      onChanged: (v) => setSheetState(() => anonymous = v),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              if (subjectCtrl.text.trim().isEmpty || msgCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('Please enter both subject and details.')),
                                );
                                return;
                              }
                              final messenger = ScaffoldMessenger.of(context);
                              setSheetState(() => submitting = true);
                              final res = await ApiService.submitFeedbackComplaint(
                                type: isComplaint ? 'complaint' : 'feedback',
                                category: category,
                                subject: subjectCtrl.text.trim(),
                                message: msgCtrl.text.trim(),
                                studentId: selectedStudentId,
                                rating: isComplaint ? null : rating,
                                isAnonymous: isComplaint ? false : anonymous,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                _load();
                                messenger.showSnackBar(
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
                          : Text(isComplaint ? 'Submit Complaint' : 'Submit Feedback'),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final complaints = _items.where((e) => e['type'] == 'complaint').toList();
    final feedbacks = _items.where((e) => e['type'] == 'feedback').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback & Complaints'),
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: isDark ? Colors.white54 : AppTheme.grey,
          indicatorColor: AppTheme.primary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          tabs: [
            Tab(text: 'Complaints (${complaints.length})'),
            Tab(text: 'Feedback (${feedbacks.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openSubmitSheet(context, isComplaint: _tabController.index == 0),
        icon: const Icon(Icons.add_rounded),
        label: AnimatedBuilder(
          animation: _tabController,
          builder: (_, __) => Text(
            _tabController.index == 0 ? 'New Complaint' : 'Give Feedback',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(complaints, isComplaint: true),
                _buildList(feedbacks, isComplaint: false),
              ],
            ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> list, {required bool isComplaint}) {
    if (list.isEmpty) {
      return EmptyStateWidget(
        icon: isComplaint ? Icons.support_agent_rounded : Icons.rate_review_outlined,
        title: isComplaint ? 'No complaints submitted' : 'No feedback shared yet',
        subtitle: isComplaint
            ? 'Tap "New Complaint" below to raise a helpdesk ticket with the school.'
            : 'Tap "Give Feedback" below to share your ratings and suggestions.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
        itemCount: list.length,
        itemBuilder: (context, idx) {
          final item = list[idx];
          final status = (item['status'] ?? 'open').toString();
          final statusColor = status == 'resolved' || status == 'reviewed'
              ? AppTheme.green
              : (status == 'in_progress' ? AppTheme.orange : AppTheme.red);
          final rating = item['rating'] as int?;
          final reply = item['admin_reply']?.toString();

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge(
                        label: item['category']?.toString() ?? 'General',
                        color: AppTheme.primary,
                      ),
                      const Spacer(),
                      StatusBadge(
                        label: status.replaceAll('_', ' ').toUpperCase(),
                        color: statusColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item['subject']?.toString() ?? '',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  if (rating != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < rating ? Icons.star_rounded : Icons.star_border_rounded,
                          color: AppTheme.amber,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    item['message']?.toString() ?? '',
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.grey, height: 1.35),
                  ),
                  if (reply != null && reply.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.green.withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'School Admin Response:',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.green),
                          ),
                          const SizedBox(height: 2),
                          Text(reply, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (item['student_name'] != null)
                        Text(
                          'Student: ${item['student_name']}',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.primary),
                        )
                      else
                        const SizedBox.shrink(),
                      Text(
                        item['created_at']?.toString() ?? '',
                        style: const TextStyle(fontSize: 10, color: AppTheme.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
