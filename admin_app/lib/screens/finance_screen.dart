import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({Key? key}) : super(key: key);

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabController;

  // Overview
  bool _isLoadingOverview = true;
  Map<String, dynamic>? _overviewData;
  String? _overviewError;
  bool _isSendingReminder = false;

  // Fee Structures
  bool _isLoadingStructures = false;
  Map<String, dynamic>? _structuresData;
  String? _structuresError;
  List<dynamic> _classes = [];
  int? _selectedStructureClassId;

  // Payroll
  bool _isLoadingPayroll = false;
  Map<String, dynamic>? _payrollOverview;
  List<dynamic> _payrollSlips = [];
  String _payrollStatus = 'all';
  int _payrollMonth = DateTime.now().month;
  int _payrollYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index == 1 && _structuresData == null) {
          _fetchFeeStructures();
        } else if (_tabController.index == 2 && _payrollOverview == null) {
          _fetchPayroll();
        }
      }
    });
    _fetchOverview();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Data fetching ────────────────────────────────────────────────────────────

  Future<void> _fetchOverview() async {
    setState(() {
      _isLoadingOverview = true;
      _overviewError = null;
    });
    final res = await _api.getFinanceOverview();
    if (!mounted) return;
    setState(() {
      _isLoadingOverview = false;
      if (res.success && res.data != null) {
        _overviewData = res.data;
      } else {
        _overviewError = res.message;
      }
    });
  }

  Future<void> _fetchFeeStructures() async {
    setState(() {
      _isLoadingStructures = true;
      _structuresError = null;
    });
    final results = await Future.wait([
      _api.getFeeStructures(),
      _api.getStudentClasses(),
    ]);
    if (!mounted) return;
    setState(() {
      _isLoadingStructures = false;
      if (results[0].success) {
        _structuresData = results[0].data as Map<String, dynamic>?;
      } else {
        _structuresError = results[0].message;
      }
      if (results[1].success && results[1].data != null) {
        _classes = results[1].data as List<dynamic>;
      }
    });
  }

  Future<void> _fetchPayroll() async {
    setState(() => _isLoadingPayroll = true);
    final results = await Future.wait([
      _api.getPayrollOverview(month: _payrollMonth, year: _payrollYear),
      _api.getPayrollSlips(
          month: _payrollMonth,
          year: _payrollYear,
          status: _payrollStatus != 'all' ? _payrollStatus : null),
    ]);
    setState(() {
      _isLoadingPayroll = false;
      if (results[0].success) _payrollOverview = results[0].data as Map<String, dynamic>?;
      if (results[1].success) _payrollSlips = results[1].data as List<dynamic>;
    });
  }

  Future<void> _sendBulkReminder() async {
    setState(() => _isSendingReminder = true);
    final res = await _api.sendFeeReminder(
      message:
          'Dear Parent, this is a gentle reminder to clear outstanding school fees at your earliest convenience.',
    );
    setState(() => _isSendingReminder = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
      ));
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Finance & Cash Counter',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 18, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              final idx = _tabController.index;
              if (idx == 0) _fetchOverview();
              if (idx == 1) _fetchFeeStructures();
              if (idx == 2) _fetchPayroll();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.royalBlue,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.royalBlue,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Fee Structures'),
            Tab(text: 'Payroll'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildFeeStructuresTab(),
          _buildPayrollTab(),
        ],
      ),
    );
  }

  // ── Tab 1: Overview ──────────────────────────────────────────────────────────

  Widget _buildOverviewTab() {
    if (_isLoadingOverview && _overviewData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_overviewError != null && _overviewData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.textMuted),
              const SizedBox(height: 12),
              Text(_overviewError!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textMuted)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _fetchOverview,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final summary = (_overviewData?['summary'] as Map<String, dynamic>?) ?? {};
    final recent = (_overviewData?['recent_payments'] as List<dynamic>?) ?? [];
    final paymentMethods = (_overviewData?['payment_methods'] as List<dynamic>?) ?? [];
    final classDues = (_overviewData?['class_dues'] as List<dynamic>?) ?? [];

    return RefreshIndicator(
      onRefresh: _fetchOverview,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary banner
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Month Collections',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(
                    'NPR ${(summary['month_total'] as num?)?.toInt() ?? 0}',
                    style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800),
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Today's Intake",
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            'NPR ${(summary['today_total'] as num?)?.toInt() ?? 0}',
                            style: const TextStyle(
                                color: AppTheme.gold,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Total Outstanding Dues',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            'NPR ${(summary['total_dues'] as num?)?.toInt() ?? 0}',
                            style: const TextStyle(
                                color: Color(0xFFF87171),
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Remind button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSendingReminder ? null : _sendBulkReminder,
                icon: _isSendingReminder
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.notifications_active, size: 18),
                label: const Text(
                    'Send Dues Reminders to Parents (Push/SMS)'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.crimson,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),

            // Today's Payment Method Breakdown
            if (paymentMethods.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text("Today's Collection Channels",
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: paymentMethods.map((m) {
                  final method = (m['method'] ?? 'Cash').toString();
                  final amount = (m['amount'] as num?)?.toInt() ?? 0;
                  final count = (m['count'] as num?)?.toInt() ?? 0;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(method,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMuted)),
                        const SizedBox(height: 2),
                        Text('NPR $amount',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.emerald)),
                        Text('$count receipt${count == 1 ? '' : 's'}',
                            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],

            // Class-wise Outstanding Dues
            if (classDues.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text('Class-Wise Outstanding Dues',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...classDues.map((cd) {
                final dues = (cd['dues'] as num?)?.toInt() ?? 0;
                final students = (cd['students'] as num?)?.toInt() ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.roseLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.school_rounded, color: AppTheme.crimson, size: 18),
                    ),
                    title: Text(cd['class_name']?.toString() ?? 'Class',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text('$students students enrolled',
                        style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                    trailing: Text(
                      'NPR $dues',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppTheme.crimson,
                      ),
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 22),

            // Recent transactions
            Text('Recent Fee Transactions',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: const Text('No recent receipts recorded.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              )
            else
              ...recent.map((p) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.emeraldLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.check_circle,
                            color: AppTheme.emerald, size: 20),
                      ),
                      title: Text(p['student_name'] ?? 'Student',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                          '${p['payment_method'] ?? 'Cash'} • ${p['created_at'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textMuted)),
                      trailing: Text(
                        '+ NPR ${(p['amount'] as num?)?.toInt() ?? 0}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.emerald),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  // ── Tab 2: Fee Structures ────────────────────────────────────────────────────

  Widget _buildFeeStructuresTab() {
    if (_isLoadingStructures) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_structuresError != null && _structuresData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.textMuted),
              const SizedBox(height: 12),
              Text(_structuresError!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textMuted)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _fetchFeeStructures,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final allStructures =
        ((_structuresData?['data'] ?? _structuresData?['structures'])
                as List<dynamic>?) ??
            [];

    final filteredStructures = _selectedStructureClassId == null
        ? allStructures
        : allStructures.where((s) {
            final cid = (s['class_id'] as num?)?.toInt();
            return cid == null || cid == _selectedStructureClassId;
          }).toList();

    final totalAmount = filteredStructures.fold<int>(
      0,
      (sum, s) => sum + ((s['amount'] as num?)?.toInt() ?? 0),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 74),
        child: FloatingActionButton.extended(
          heroTag: null,
          backgroundColor: AppTheme.royalBlue,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('New Structure',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: () => _showStructureSheet(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchFeeStructures,
        child: Column(
          children: [
            // Class Filter Bar
            if (_classes.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildClassFilterChip(null, 'All Classes (${allStructures.length})'),
                      const SizedBox(width: 8),
                      ..._classes.map((c) {
                        final cid = (c['id'] as num?)?.toInt();
                        if (cid == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _buildClassFilterChip(cid, c['class_name']?.toString() ?? 'Class'),
                        );
                      }),
                    ],
                  ),
                ),
              ),

            // Summary Strip
            if (filteredStructures.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${filteredStructures.length} Fee Plan${filteredStructures.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.royalBlue,
                        ),
                      ),
                      Text(
                        'Combined: NPR $totalAmount',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.royalBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Expanded(
              child: filteredStructures.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
                      children: [
                        const SizedBox(height: 60),
                        Center(
                          child: Column(
                            children: [
                              const Icon(Icons.request_quote_outlined,
                                  size: 56, color: AppTheme.textMuted),
                              const SizedBox(height: 12),
                              Text('No fee structures found.',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: AppTheme.textMuted, fontSize: 15)),
                              const SizedBox(height: 8),
                              const Text(
                                'Tap + New Structure to create tuition, transport, or hostel fee plans.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 150),
                      itemCount: filteredStructures.length,
                      itemBuilder: (ctx, idx) {
                        final s = Map<String, dynamic>.from(filteredStructures[idx] as Map);
                        final feeType = (s['fee_type'] ?? s['category_name'] ?? s['type'] ?? 'Tuition').toString();
                        final freq = (s['frequency_label'] ?? s['frequency'] ?? 'Monthly').toString();
                        final className = (s['class_name'] ?? 'All Classes').toString();
                        final appliesTo = (s['applies_to'] ?? 'all').toString();
                        final isActive = s['is_active'] != false;
                        final desc = s['description']?.toString();
                        final typeColor = _feeTypeColor(feeType);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: typeColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(_feeTypeIcon(feeType), color: typeColor, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s['name']?.toString() ?? 'Fee Structure',
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                          ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              _buildFeeBadge(feeType, typeColor),
                                              _buildFeeBadge(className, AppTheme.royalBlue),
                                              _buildFeeBadge(freq, AppTheme.purple),
                                              if (appliesTo != 'all')
                                                _buildFeeBadge(appliesTo.replaceAll('_', ' ').toUpperCase(), AppTheme.amber),
                                              if (!isActive)
                                                _buildFeeBadge('INACTIVE', AppTheme.crimson),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'NPR ${(s['amount'] as num?)?.toInt() ?? 0}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppTheme.emerald,
                                      ),
                                    ),
                                  ],
                                ),
                                if (desc != null && desc.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    desc,
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                  ),
                                ],
                                const Divider(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.royalBlue,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: const Icon(Icons.edit_outlined, size: 15),
                                      label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                      onPressed: () => _showStructureSheet(existing: s),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.crimson,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                      label: const Text('Delete', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                      onPressed: () => _confirmDeleteStructure(s['id']),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassFilterChip(int? classId, String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _selectedStructureClassId == classId;
    return GestureDetector(
      onTap: () => setState(() => _selectedStructureClassId = classId),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.royalBlue : (isDark ? AppTheme.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.royalBlue : (isDark ? AppTheme.darkBorder : AppTheme.borderLight),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? Colors.white : AppTheme.textMain),
          ),
        ),
      ),
    );
  }

  Widget _buildFeeBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Color _feeTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'transport':
        return const Color(0xFFD97706);
      case 'hostel':
        return AppTheme.purple;
      case 'exam':
        return AppTheme.crimson;
      case 'tuition':
        return AppTheme.royalBlue;
      default:
        return AppTheme.emerald;
    }
  }

  IconData _feeTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'transport':
        return Icons.directions_bus_rounded;
      case 'hostel':
        return Icons.bed_rounded;
      case 'exam':
        return Icons.assignment_turned_in_rounded;
      case 'tuition':
        return Icons.school_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  void _showStructureSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final amountCtrl = TextEditingController(
      text: existing?['amount'] != null ? (existing!['amount'] as num).toInt().toString() : '',
    );
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');

    final allowedTypes = ['Tuition', 'Transport', 'Hostel', 'Exam', 'Other'];
    final existingType = existing?['fee_type']?.toString() ?? existing?['category_name']?.toString() ?? 'Tuition';
    String feeType = allowedTypes.contains(existingType) ? existingType : 'Tuition';

    const allowedFreq = ['monthly', 'once', 'quarterly', 'half_yearly', 'yearly'];
    final existingFreq = existing?['frequency']?.toString() ?? 'monthly';
    String frequency = allowedFreq.contains(existingFreq) ? existingFreq : 'monthly';

    const allowedApplies = ['all', 'hostel', 'day_hostel'];
    final existingApplies = existing?['applies_to']?.toString() ?? 'all';
    String appliesTo = allowedApplies.contains(existingApplies) ? existingApplies : 'all';

    int? selectedClassId = (existing?['class_id'] as num?)?.toInt();
    bool isActive = existing?['is_active'] != false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 16, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: AppTheme.iosHandle()),
                const SizedBox(height: 16),
                Text(isEdit ? 'Edit Fee Structure' : 'Create Fee Structure',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Structure Name *',
                      hintText: 'e.g. Monthly Tuition Fee Grade 10',
                      isDense: true),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Amount (NPR) *',
                            hintText: 'e.g. 4500',
                            isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: frequency,
                        decoration: const InputDecoration(labelText: 'Frequency', isDense: true),
                        items: const [
                          DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                          DropdownMenuItem(value: 'once', child: Text('One-time')),
                          DropdownMenuItem(value: 'quarterly', child: Text('Quarterly')),
                          DropdownMenuItem(value: 'half_yearly', child: Text('Half-Yearly')),
                          DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                        ],
                        onChanged: (val) => setS(() => frequency = val ?? 'monthly'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: feeType,
                        decoration: const InputDecoration(labelText: 'Fee Type', isDense: true),
                        items: allowedTypes
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (val) => setS(() => feeType = val ?? 'Tuition'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: appliesTo,
                        decoration: const InputDecoration(labelText: 'Applies To', isDense: true),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Students')),
                          DropdownMenuItem(value: 'hostel', child: Text('Hostel Boarders')),
                          DropdownMenuItem(value: 'day_hostel', child: Text('Day Hostel')),
                        ],
                        onChanged: (val) => setS(() => appliesTo = val ?? 'all'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_classes.isNotEmpty)
                  (() {
                    final uniqueClasses = <int, Map<String, dynamic>>{};
                    for (final c in _classes) {
                      if (c is Map && c['id'] != null) {
                        uniqueClasses[(c['id'] as num).toInt()] = Map<String, dynamic>.from(c);
                      }
                    }
                    final items = [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('All Classes')),
                      ...uniqueClasses.values.map((c) => DropdownMenuItem<int?>(
                            value: (c['id'] as num?)?.toInt(),
                            child: Text(c['class_name']?.toString() ?? 'Class'),
                          )),
                    ];
                    final safeVal = uniqueClasses.containsKey(selectedClassId) ? selectedClassId : null;

                    return DropdownButtonFormField<int?>(
                      value: safeVal,
                      decoration: const InputDecoration(
                          labelText: 'Applicable Class (optional)', isDense: true),
                      items: items,
                      onChanged: (val) => setS(() => selectedClassId = val),
                    );
                  })(),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Description / Notes (optional)',
                      isDense: true),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active Fee Structure', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  value: isActive,
                  onChanged: (v) => setS(() => isActive = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                      if (name.isEmpty || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a valid name and amount.')),
                        );
                        return;
                      }
                      Navigator.pop(ctx);
                      final payload = <String, dynamic>{
                        'name': name,
                        'amount': amount,
                        'fee_type': feeType,
                        'frequency': frequency,
                        'applies_to': appliesTo,
                        'class_id': selectedClassId,
                        'description': descCtrl.text.trim(),
                        'is_active': isActive,
                      };
                      final res = isEdit
                          ? await _api.updateFeeStructure((existing['id'] as num).toInt(), payload)
                          : await _api.createFeeStructure(payload);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(res.message),
                          backgroundColor: res.success
                              ? AppTheme.emerald
                              : AppTheme.crimson,
                        ));
                        if (res.success) _fetchFeeStructures();
                      }
                    },
                    child: Text(isEdit ? 'Save Changes' : 'Create Fee Structure'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteStructure(dynamic id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Fee Structure'),
        content: const Text(
            'Are you sure you want to delete this fee structure? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await _api.deleteFeeStructure(id as int);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res.message),
                  backgroundColor:
                      res.success ? AppTheme.emerald : AppTheme.crimson,
                ));
                if (res.success) _fetchFeeStructures();
              }
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.crimson),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // ── Tab 3: Payroll ───────────────────────────────────────────────────────────

  Widget _buildPayrollTab() {
    if (_isLoadingPayroll) {
      return const Center(child: CircularProgressIndicator());
    }

    final overview = _payrollOverview ?? {};
    final slips = _payrollSlips;

    return RefreshIndicator(
      onRefresh: _fetchPayroll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          // Month / Year selector
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _payrollMonth,
                      isExpanded: true,
                      items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text([
                                'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                                'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                              ][i]))),
                      onChanged: (val) {
                        setState(() => _payrollMonth = val!);
                        _fetchPayroll();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _payrollYear,
                      isExpanded: true,
                      items: List.generate(
                          5,
                          (i) => DropdownMenuItem(
                              value: DateTime.now().year - 2 + i,
                              child: Text(
                                  '${DateTime.now().year - 2 + i}'))),
                      onChanged: (val) {
                        setState(() => _payrollYear = val!);
                        _fetchPayroll();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Payroll overview card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.greenGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: AppTheme.emerald.withOpacity(0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _PayrollStat(
                  label: 'Total Payable',
                  value:
                      'NPR ${(overview['total_payable'] ?? 0).toInt()}',
                  color: Colors.white,
                ),
                Container(
                    width: 1, height: 40, color: Colors.white24),
                _PayrollStat(
                  label: 'Paid This Month',
                  value:
                      'NPR ${(overview['total_paid'] ?? 0).toInt()}',
                  color: const Color(0xFFBEF0DB),
                ),
                Container(
                    width: 1, height: 40, color: Colors.white24),
                _PayrollStat(
                  label: 'Pending',
                  value:
                      '${overview['pending_count'] ?? slips.where((s) => s['status'] == 'pending').length}',
                  color: AppTheme.gold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Status filter
          Row(
            children: ['all', 'pending', 'paid'].map((s) {
              final selected = _payrollStatus == s;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(s[0].toUpperCase() + s.substring(1)),
                  selected: selected,
                  selectedColor: AppTheme.royalBlue.withOpacity(0.15),
                  onSelected: (_) {
                    setState(() => _payrollStatus = s);
                    _fetchPayroll();
                  },
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppTheme.royalBlue : AppTheme.textMuted,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Salary slips list
          if (slips.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                  child: Text('No salary slips for the selected period.',
                      style: TextStyle(color: AppTheme.textMuted))),
            )
          else
            ...slips.map((slip) {
              final isPaid = slip['status'] == 'paid';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.royalBlue.withOpacity(0.1),
                        child: Text(
                          (slip['name'] as String? ?? 'T')[0].toUpperCase(),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.royalBlue),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slip['name'] ?? 'Staff Member',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              slip['designation'] ?? slip['role'] ?? 'Teacher',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'NPR ${(slip['net_salary'] ?? slip['amount'] ?? 0).toInt()}',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: context.textMainColor),
                          ),
                          const SizedBox(height: 4),
                          if (isPaid)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color: AppTheme.emeraldLight,
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Text('PAID',
                                  style: TextStyle(
                                      color: AppTheme.emerald,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10)),
                            )
                          else
                            GestureDetector(
                              onTap: () =>
                                  _markSlipPaid(slip['id'], slip['type'] ?? 'teacher'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: AppTheme.goldLight,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: AppTheme.gold.withOpacity(0.4))),
                                child: const Text('MARK PAID',
                                    style: TextStyle(
                                        color: AppTheme.gold,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10)),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _markSlipPaid(dynamic id, String type) async {
    final res = await _api.markPayrollPaid(id as int, type,
        paymentMethod: 'cash',
        paymentDate: DateTime.now().toIso8601String().substring(0, 10));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
      ));
      if (res.success) _fetchPayroll();
    }
  }
}

class _PayrollStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PayrollStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }
}
