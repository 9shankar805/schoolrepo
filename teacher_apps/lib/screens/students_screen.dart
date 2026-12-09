import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../widgets/common_widgets.dart';
import '../providers/teacher_provider.dart';
import '../services/api_service.dart';

class StudentsScreen extends StatefulWidget {
  final String? filterClass;
  const StudentsScreen({super.key, this.filterClass});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedClass = 'All';
  String _selectedType = 'All'; // 'All' | 'Bus' | 'Hostel' | 'Siblings'

  String _normalize(String text) {
    return text
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
  }

  List<String> _getClassOptions(TeacherProvider teacher) {
    final opts = <String>['All'];
    if (teacher.teacherClasses.isNotEmpty) {
      for (final c in teacher.teacherClasses) {
        if (!c.section.contains('Mt. Everest') &&
            !c.section.contains('Annapurna') &&
            !c.section.contains('Science A') &&
            !c.section.contains('Mgmt A') &&
            !opts.contains(c.section)) {
          opts.add(c.section);
        }
      }
    }
    for (final s in teacher.studentList) {
      final sec = s.displayClassSection;
      if (sec.isNotEmpty &&
          !sec.contains('Mt. Everest') &&
          !sec.contains('Annapurna') &&
          !sec.startsWith('A') &&
          !sec.startsWith('B') &&
          !sec.startsWith('C') &&
          !opts.contains(sec)) {
        opts.add(sec);
      }
    }
    return opts;
  }

  bool _matchesClass(Student s, String selectedClass, [List<TeacherClass>? teacherClasses]) {
    if (selectedClass == 'All') return true;

    final targetNorm = _normalize(selectedClass);
    final secNorm = _normalize(s.displayClassSection);

    // 1. ID-based matching if matching TeacherClass with IDs is found
    if (teacherClasses != null && s.classId != null) {
      for (final tc in teacherClasses) {
        if (_normalize(tc.section) == targetNorm || _normalize(tc.name) == targetNorm) {
          if (tc.classId != null) {
            if (tc.classId != s.classId) return false;
            if (tc.sectionId != null && s.sectionId != null) {
              return tc.sectionId == s.sectionId;
            }
            return true;
          }
        }
      }
    }

    // 2. Direct normalized exact match
    if (secNorm == targetNorm) return true;

    // 3. Decomposed Class & Section exact matching (never substring match section 'a' against 'class')
    String targetClass = targetNorm;
    String targetSection = '';
    if (targetNorm.contains('-')) {
      final idx = targetNorm.lastIndexOf('-');
      targetClass = targetNorm.substring(0, idx).trim();
      targetSection = targetNorm.substring(idx + 1).trim();
    }

    String studentClass = s.className != null && s.className!.trim().isNotEmpty
        ? _normalize(s.className!)
        : '';
    String studentSection = s.sectionName != null && s.sectionName!.trim().isNotEmpty
        ? _normalize(s.sectionName!)
        : '';

    if (studentClass.isEmpty || studentSection.isEmpty) {
      if (secNorm.contains('-')) {
        final idx = secNorm.lastIndexOf('-');
        if (studentClass.isEmpty) studentClass = secNorm.substring(0, idx).trim();
        if (studentSection.isEmpty) studentSection = secNorm.substring(idx + 1).trim();
      } else {
        if (studentClass.isEmpty) studentClass = secNorm;
      }
    }

    String cleanC(String c) => c.replaceAll(RegExp(r'^(class|grade)\s*'), '').trim();
    String cleanS(String sec) => sec.replaceAll(RegExp(r'^(section|sec)\s*'), '').trim();

    final cTarget = cleanC(targetClass);
    final cStudent = cleanC(studentClass);
    final sTarget = cleanS(targetSection);
    final sStudent = cleanS(studentSection);

    if (cTarget != cStudent && targetClass != studentClass) {
      return false;
    }

    if (sTarget.isNotEmpty) {
      return sTarget == sStudent;
    }

    return true;
  }

  List<Student> _getClassAndQueryFiltered(TeacherProvider teacher) {
    List<Student> list = teacher.studentList;

    if (_selectedClass != 'All') {
      list = list.where((s) => _matchesClass(s, _selectedClass, teacher.teacherClasses)).toList();
    } else if (teacher.teacherClasses.isNotEmpty) {
      list = list.where((s) {
        return teacher.teacherClasses.any((tc) => _matchesClass(s, tc.section, teacher.teacherClasses));
      }).toList();
    }

    if (_query.isNotEmpty) {
      final q = _query.toLowerCase().trim();
      list = list.where((s) =>
          s.name.toLowerCase().contains(q) ||
          s.rollNo.toLowerCase().contains(q) ||
          s.displayClassSection.toLowerCase().contains(q) ||
          (s.busRoute?.toLowerCase().contains(q) ?? false) ||
          (s.hostelName?.toLowerCase().contains(q) ?? false)).toList();
    }
    return list;
  }

  List<Student> _getFiltered(TeacherProvider teacher) {
    final base = _getClassAndQueryFiltered(teacher);
    if (_selectedType == 'Bus') {
      return base.where((s) => s.isBusStudent).toList();
    }
    if (_selectedType == 'Hostel') {
      return base.where((s) => s.isHostelStudent).toList();
    }
    if (_selectedType == 'Siblings') {
      return base.where((s) => s.hasSiblings).toList();
    }
    return base;
  }

  Color _gradeColor(String g) {
    if (g.startsWith('A')) return AppTheme.green;
    if (g.startsWith('B')) return AppTheme.blue;
    if (g.startsWith('C')) return AppTheme.orange;
    return AppTheme.red;
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.darkSubtext),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkSubtext),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.filterClass != null) _selectedClass = widget.filterClass!;
  }

  @override
  Widget build(BuildContext context) {
    final teacher = Provider.of<TeacherProvider>(context);
    final classOptions = _getClassOptions(teacher);
    final baseFiltered = _getClassAndQueryFiltered(teacher);
    final filtered = _getFiltered(teacher);
    final busCount = baseFiltered.where((s) => s.isBusStudent).length;
    final hostelCount = baseFiltered.where((s) => s.isHostelStudent).length;
    final siblingCount = baseFiltered.where((s) => s.hasSiblings).length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        leading: CircleIconButton(
            icon: Icons.arrow_back_ios_new,
            onTap: () => Navigator.pop(context), size: 38),
        leadingWidth: 60,
        actions: [
          if (teacher.teacherClasses.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primary),
              tooltip: 'Add Student',
              onPressed: () => _showAddStudentModal(context, teacher),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search students...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.grey),
              filled: true,
              fillColor: isDark ? AppTheme.darkCard : Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: classOptions.length,
            itemBuilder: (_, i) {
              final opt = classOptions[i];
              final sel = opt == _selectedClass;
              return GestureDetector(
                onTap: () => setState(() => _selectedClass = opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: sel ? const LinearGradient(
                        colors: [AppTheme.primary, AppTheme.secondary]) : null,
                    color: sel ? null : (isDark ? AppTheme.darkCard : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(opt, style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : AppTheme.grey)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _typeFilterChip('All', 'All (${baseFiltered.length})', Icons.groups_rounded, AppTheme.primary, isDark),
              _typeFilterChip('Bus', 'Bus ($busCount)', Icons.directions_bus_rounded, AppTheme.orange, isDark),
              _typeFilterChip('Hostel', 'Hostel ($hostelCount)', Icons.hotel_rounded, const Color(0xFF7C3AED), isDark),
              _typeFilterChip('Siblings', 'Siblings ($siblingCount)', Icons.people_alt_rounded, AppTheme.purple, isDark),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => teacher.refreshAll(),
            child: filtered.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.person_search_rounded,
                                size: 44, color: AppTheme.primary),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _query.isNotEmpty
                                ? 'कुनै विद्यार्थी फेला परेन'
                                : '$_selectedClass मा कुनै विद्यार्थी फेला परेन',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : AppTheme.dark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _query.isNotEmpty
                                ? 'No students matching "$_query"'
                                : 'No students found for $_selectedClass. Pull down to refresh.',
                            style: const TextStyle(fontSize: 12, color: AppTheme.grey),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      return AppCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => StudentDetailScreen(student: s))),
                        child: Row(children: [
                          s.photoUrl != null && s.photoUrl!.isNotEmpty
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: s.photoUrl!,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _gradeColor(s.grade).withOpacity(0.2),
                                      ),
                                      child: const Center(
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(colors: [
                                          _gradeColor(s.grade),
                                          _gradeColor(s.grade).withOpacity(0.6),
                                        ]),
                                      ),
                                      child: Center(
                                        child: Text(
                                          s.avatar,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [
                                      _gradeColor(s.grade),
                                      _gradeColor(s.grade).withOpacity(0.6),
                                    ]),
                                  ),
                                  child: Center(
                                    child: Text(
                                      s.avatar,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.name, style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(
                              '${s.displayClassSection} • Roll #${s.rollNo}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(children: [
                              const Icon(Icons.school_outlined, size: 12, color: AppTheme.grey),
                              const SizedBox(width: 4),
                              Text('GPA: ${s.gpa.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.grey)),
                              const SizedBox(width: 10),
                              const Icon(Icons.how_to_reg_outlined, size: 12, color: AppTheme.grey),
                              const SizedBox(width: 4),
                              Text('${(s.attendance * 100).toInt()}%',
                                  style: TextStyle(fontSize: 11,
                                      color: s.attendance >= 0.85 ? AppTheme.green
                                          : s.attendance >= 0.75 ? AppTheme.orange : AppTheme.red)),
                            ]),
                            if (s.isBusStudent || s.isHostelStudent || s.hasSiblings) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (s.isHostelStudent)
                                    _miniStatusTag(
                                      Icons.hotel_rounded,
                                      s.hostelRoom != null && s.hostelRoom!.isNotEmpty
                                          ? 'Hostel • ${s.hostelRoom}'
                                          : (s.hostelName ?? 'Hostel'),
                                      const Color(0xFF7C3AED),
                                    ),
                                  if (s.isBusStudent)
                                    _miniStatusTag(
                                      Icons.directions_bus_rounded,
                                      s.busRoute != null && s.busRoute!.isNotEmpty
                                          ? 'Bus • ${s.busRoute}'
                                          : 'Bus Student',
                                      AppTheme.orange,
                                    ),
                                  if (s.hasSiblings)
                                    _miniStatusTag(
                                      Icons.people_alt_rounded,
                                      s.siblings.length == 1
                                          ? 'Sibling: ${s.siblings.first.name}'
                                          : '${s.siblings.length} Siblings',
                                      AppTheme.purple,
                                    ),
                                ],
                              ),
                            ],
                          ])),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            GradeBadge(grade: s.grade),
                            const SizedBox(height: 4),
                            Text('#${s.rank}', style: const TextStyle(
                                fontSize: 11, color: AppTheme.grey)),
                          ]),
                        ]),
                      ).animate().fadeIn(delay: (i * 50).ms);
                    },
                  ),
          ),
        ),
      ]),
    );
  }

  void _showAddStudentModal(BuildContext context, TeacherProvider teacher) {
    final classes = teacher.teacherClasses.where((c) => c.classId != null).toList();
    TeacherClass? selectedTc = classes.isNotEmpty ? classes.first : null;
    if (_selectedClass != 'All' && classes.isNotEmpty) {
      final matched = classes.where((c) => _normalize(c.section) == _normalize(_selectedClass)).firstOrNull;
      if (matched != null) selectedTc = matched;
    }

    final nameCtrl = TextEditingController();
    final rollCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final parentCtrl = TextEditingController();
    final parentPhoneCtrl = TextEditingController();
    final motherCtrl = TextEditingController();
    final motherPhoneCtrl = TextEditingController();
    String selectedGender = 'male';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primary, size: 22),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Add New Student', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      Text('Enroll student into your class', style: TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                    ])),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(sheetCtx)),
                  ]),
                  const Divider(height: 16),

                  if (classes.isNotEmpty) ...[
                    const Text('Class & Section', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<TeacherClass>(
                          isExpanded: true,
                          value: selectedTc,
                          items: classes.map((c) => DropdownMenuItem(
                            value: c,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('${c.name} (${c.section})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          )).toList(),
                          onChanged: (val) => setModal(() => selectedTc = val),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  Row(children: [
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: rollCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Roll No',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.numbers_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Student Full Name *',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.person_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),

                  Row(children: [
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.male_rounded, size: 16),
                        label: const Center(child: Text('Male')),
                        selected: selectedGender == 'male',
                        onSelected: (v) { if (v) setModal(() => selectedGender = 'male'); },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.female_rounded, size: 16),
                        label: const Center(child: Text('Female')),
                        selected: selectedGender == 'female',
                        onSelected: (v) { if (v) setModal(() => selectedGender = 'female'); },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.transgender_rounded, size: 16),
                        label: const Center(child: Text('Other')),
                        selected: selectedGender == 'other',
                        onSelected: (v) { if (v) setModal(() => selectedGender = 'other'); },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),

                  TextField(
                    controller: addressCtrl,
                    decoration: InputDecoration(
                      labelText: 'Address',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.location_on_outlined, size: 16),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: parentCtrl,
                        decoration: InputDecoration(
                          labelText: 'Guardian Name',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.family_restroom_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: parentPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Guardian Phone',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.phone_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: motherCtrl,
                        decoration: InputDecoration(
                          labelText: 'Mother Name',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.person_outline_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: motherPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Mother Phone',
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          prefixIcon: const Icon(Icons.phone_rounded, size: 16),
                          filled: true,
                          fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: isSaving ? null : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(backgroundColor: AppTheme.red, content: Text('Please enter student full name')),
                          );
                          return;
                        }

                        setModal(() => isSaving = true);
                        final payload = <String, dynamic>{
                          'name': name,
                          'roll_no': rollCtrl.text.trim(),
                          'gender': selectedGender,
                          'address': addressCtrl.text.trim(),
                          'parent_name': parentCtrl.text.trim(),
                          'parent_phone': parentPhoneCtrl.text.trim(),
                          'father_name': parentCtrl.text.trim(),
                          'father_phone': parentPhoneCtrl.text.trim(),
                          'mother_name': motherCtrl.text.trim(),
                          'mother_phone': motherPhoneCtrl.text.trim(),
                          if (selectedTc?.classId != null) 'class_id': selectedTc!.classId,
                          if (selectedTc?.sectionId != null) 'section_id': selectedTc!.sectionId,
                        };

                        final res = await ApiService().createClassStudent(payload);
                        if (!context.mounted) return;
                        if (!res.success) {
                          setModal(() => isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(backgroundColor: AppTheme.red,
                                content: Text(res.message.isNotEmpty ? res.message : 'Failed to add student')),
                          );
                          return;
                        }

                        await Future.wait([teacher.fetchStudents(), teacher.fetchClasses()]);
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(backgroundColor: AppTheme.green, content: Text('Student "$name" added successfully!')),
                          );
                        }
                      },
                      icon: isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: Text(isSaving ? 'Adding Student...' : 'Add Student',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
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

  Widget _typeFilterChip(String key, String label, IconData icon, Color color, bool isDark) {
    final selected = _selectedType == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : (isDark ? AppTheme.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? color : color.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: selected ? Colors.white : color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : (isDark ? Colors.white70 : AppTheme.dark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStatusTag(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class StudentDetailScreen extends StatelessWidget {
  final Student student;
  const StudentDetailScreen({super.key, required this.student});

  // ─── BUS ASSIGN MODAL ──────────────────────────────────────────────────────
  void _showAssignBusModal(BuildContext context, Student student) {
    final api = ApiService();
    List<Map<String, dynamic>> routes = [];
    List<Map<String, dynamic>> stops = [];
    int? selectedRouteId = student.busRouteId;
    String? selectedRouteName = student.busRoute;
    int? selectedStopId = student.busStopId;
    String? selectedStopName = student.busStop;
    bool loadingRoutes = true;
    bool loadingStops = false;
    bool didInitLoad = false;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          Future<void> loadStops(int routeId, {bool preserveSelected = false}) async {
            setModal(() {
              loadingStops = true;
              stops = [];
              if (!preserveSelected) {
                selectedStopId = null;
                selectedStopName = null;
              }
            });
            final res = await api.getBusStops(routeId);
            if (!ctx.mounted) return;
            if (res.success && res.data != null) {
              final list = (res.data as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
              final hasStop = selectedStopId != null &&
                  list.any((s) => (s['id'] is int ? s['id'] as int : int.tryParse(s['id']?.toString() ?? '')) == selectedStopId);
              setModal(() {
                stops = list;
                loadingStops = false;
                if (!hasStop) {
                  selectedStopId = null;
                  if (!preserveSelected) selectedStopName = null;
                }
              });
            } else {
              setModal(() => loadingStops = false);
            }
          }

          Future<void> loadRoutes() async {
            setModal(() => loadingRoutes = true);
            final res = await api.getBusRoutes();
            if (!ctx.mounted) return;
            if (res.success && res.data != null) {
              final list = (res.data as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
              final hasRoute = selectedRouteId != null &&
                  list.any((r) => (r['id'] is int ? r['id'] as int : int.tryParse(r['id']?.toString() ?? '')) == selectedRouteId);
              setModal(() {
                routes = list;
                loadingRoutes = false;
                if (!hasRoute) {
                  selectedRouteId = null;
                }
              });
              if (hasRoute && selectedRouteId != null) {
                loadStops(selectedRouteId!, preserveSelected: true);
              }
            } else {
              setModal(() => loadingRoutes = false);
            }
          }

          if (!didInitLoad) {
            didInitLoad = true;
            loadRoutes();
          }

          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                  Row(children: [
                    Container(padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.orange.withOpacity(0.12), shape: BoxShape.circle),
                        child: const Icon(Icons.directions_bus_rounded, color: AppTheme.orange, size: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Assign Bus Route', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                      Text('For ${student.name}', style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                    ])),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(sheetCtx)),
                  ]),
                  const Divider(height: 16),

                  if (student.isBusStudent) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.orange.withOpacity(0.25)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.orange),
                        const SizedBox(width: 8),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Current Route: ${student.busRoute ?? 'Unknown'}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          if (student.busStop != null && student.busStop!.isNotEmpty)
                            Text('Stop: ${student.busStop}', style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                        ])),
                      ]),
                    ),
                  ],

                  const Text('Select Route', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (loadingRoutes)
                    const Center(child: CircularProgressIndicator())
                  else if (routes.isEmpty)
                    Center(child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(children: [
                        const Icon(Icons.directions_bus_outlined, size: 32, color: AppTheme.grey),
                        const SizedBox(height: 8),
                        const Text('No bus routes found on server', style: TextStyle(color: AppTheme.grey, fontSize: 12)),
                        TextButton(onPressed: loadRoutes, child: const Text('Retry')),
                      ]),
                    ))
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          borderRadius: BorderRadius.circular(12),
                          value: routes.any((r) => (r['id'] is int ? r['id'] as int : int.tryParse(r['id']?.toString() ?? '')) == selectedRouteId)
                              ? selectedRouteId
                              : null,
                          hint: const Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Choose bus route...', style: TextStyle(fontSize: 13))),
                          items: routes.map((r) {
                            final id = r['id'] is int ? r['id'] as int : int.tryParse(r['id']?.toString() ?? '') ?? 0;
                            final name = r['name']?.toString() ?? r['route_name']?.toString() ?? 'Route $id';
                            return DropdownMenuItem(value: id, child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ));
                          }).toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            final r = routes.firstWhere((e) => (e['id'] is int ? e['id'] as int : int.tryParse(e['id']?.toString() ?? '')) == val, orElse: () => {});
                            setModal(() {
                              selectedRouteId = val;
                              selectedRouteName = r['name']?.toString() ?? r['route_name']?.toString() ?? 'Route $val';
                            });
                            loadStops(val);
                          },
                        ),
                      ),
                    ),

                  if (selectedRouteId != null) ...[
                    const SizedBox(height: 14),
                    const Text('Select Stop', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (loadingStops)
                      const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(12),
                            value: stops.any((s) => (s['id'] is int ? s['id'] as int : int.tryParse(s['id']?.toString() ?? '')) == selectedStopId)
                                ? selectedStopId
                                : null,
                            hint: const Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('Choose stop (optional)...', style: TextStyle(fontSize: 13))),
                            items: stops.map((s) {
                              final id = s['id'] is int ? s['id'] as int : int.tryParse(s['id']?.toString() ?? '') ?? 0;
                              final name = s['name']?.toString() ?? s['stop_name']?.toString() ?? 'Stop $id';
                              return DropdownMenuItem(value: id, child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              ));
                            }).toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              final s = stops.firstWhere((e) => (e['id'] is int ? e['id'] as int : int.tryParse(e['id']?.toString() ?? '')) == val, orElse: () => {});
                              setModal(() {
                                selectedStopId = val;
                                selectedStopName = s['name']?.toString() ?? s['stop_name']?.toString();
                              });
                            },
                          ),
                        ),
                      ),
                  ],

                  const SizedBox(height: 20),
                  Row(children: [
                    if (student.isBusStudent)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.red,
                            side: const BorderSide(color: AppTheme.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: saving ? null : () async {
                            if (student.id == null) return;
                            setModal(() => saving = true);
                            final res = await api.removeStudentBus(student.id.toString());
                            if (!context.mounted) return;
                            if (!res.success) {
                              setModal(() => saving = false);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                backgroundColor: AppTheme.red,
                                content: Text(res.message.isNotEmpty ? res.message : 'Failed to remove bus assignment'),
                              ));
                              return;
                            }
                            await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                backgroundColor: AppTheme.orange,
                                content: Text('Bus assignment removed'),
                              ));
                            }
                          },
                          icon: const Icon(Icons.remove_circle_outline_rounded, size: 16),
                          label: const Text('Remove Bus', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    if (student.isBusStudent) const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: (saving || selectedRouteId == null) ? null : () async {
                          if (student.id == null) return;
                          setModal(() => saving = true);
                          final res = await api.assignStudentBus(
                            student.id.toString(),
                            routeId: selectedRouteId,
                            stopId: selectedStopId,
                            stopName: selectedStopName,
                          );
                          if (!context.mounted) return;
                          if (!res.success) {
                            setModal(() => saving = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              backgroundColor: AppTheme.red,
                              content: Text(res.message.isNotEmpty ? res.message : 'Failed to assign bus route'),
                            ));
                            return;
                          }
                          await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                          if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              backgroundColor: AppTheme.green,
                              content: Text('Bus route assigned: ${selectedRouteName ?? ''}'),
                            ));
                          }
                        },
                        icon: saving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(saving ? 'Saving...' : 'Assign Route',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── HOSTEL ASSIGN MODAL ───────────────────────────────────────────────────
  void _showAssignHostelModal(BuildContext context, Student student) {
    final api = ApiService();
    const hostelColor = Color(0xFF7C3AED);
    List<Map<String, dynamic>> rooms = [];
    int? selectedRoomId;
    int? selectedBedId;
    String? selectedRoomLabel;
    String? selectedBedLabel;
    bool loading = true;
    bool didInit = false;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          Future<void> loadSlots() async {
            setModal(() => loading = true);
            final res = await api.getHostelSlots();
            if (!ctx.mounted) return;
            if (res.success && res.data != null) {
              final list = (res.data as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
              setModal(() {
                rooms = list;
                loading = false;
              });
            } else {
              setModal(() => loading = false);
            }
          }

          if (!didInit) {
            didInit = true;
            loadSlots();
          }

          final selectedRoom = selectedRoomId == null
              ? null
              : rooms.where((r) => (r['room_id'] is int ? r['room_id'] as int : int.tryParse(r['room_id']?.toString() ?? '')) == selectedRoomId).firstOrNull;
          final beds = selectedRoom != null && selectedRoom['beds'] is List
              ? (selectedRoom['beds'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : <Map<String, dynamic>>[];

          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                  Row(children: [
                    Container(padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: hostelColor.withOpacity(0.12), shape: BoxShape.circle),
                        child: const Icon(Icons.hotel_rounded, color: hostelColor, size: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Assign Hostel Room & Bed', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                      Text('For ${student.name}', style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                    ])),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(sheetCtx)),
                  ]),
                  const Divider(height: 16),

                  if (student.isHostelStudent) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: hostelColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: hostelColor.withOpacity(0.25)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: hostelColor),
                        const SizedBox(width: 8),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Current Hostel: ${student.hostelName ?? 'Hostel'}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          if (student.hostelRoom != null && student.hostelRoom!.isNotEmpty)
                            Text('Room / Bed: ${student.hostelRoom}', style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                        ])),
                      ]),
                    ),
                  ],

                  const Text('Select Hostel & Room', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (loading)
                    const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                  else if (rooms.isEmpty)
                    Center(child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(children: [
                        const Icon(Icons.hotel_outlined, size: 32, color: AppTheme.grey),
                        const SizedBox(height: 8),
                        const Text('No available hostel beds found on server', style: TextStyle(color: AppTheme.grey, fontSize: 12)),
                        TextButton(onPressed: loadSlots, child: const Text('Retry')),
                      ]),
                    ))
                  else ...[
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          borderRadius: BorderRadius.circular(12),
                          value: rooms.any((r) => (r['room_id'] is int ? r['room_id'] as int : int.tryParse(r['room_id']?.toString() ?? '')) == selectedRoomId)
                              ? selectedRoomId
                              : null,
                          hint: const Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Choose hostel room...', style: TextStyle(fontSize: 13))),
                          items: rooms.map((r) {
                            final id = r['room_id'] is int ? r['room_id'] as int : int.tryParse(r['room_id']?.toString() ?? '') ?? 0;
                            final hName = r['hostel_name']?.toString() ?? 'Hostel';
                            final rNum = r['room_number']?.toString() ?? '$id';
                            final bCount = r['beds'] is List ? (r['beds'] as List).length : 0;
                            return DropdownMenuItem(value: id, child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('$hName • Room $rNum ($bCount available)',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ));
                          }).toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            final r = rooms.firstWhere((e) => (e['room_id'] is int ? e['room_id'] as int : int.tryParse(e['room_id']?.toString() ?? '')) == val, orElse: () => {});
                            setModal(() {
                              selectedRoomId = val;
                              selectedRoomLabel = '${r['hostel_name'] ?? 'Hostel'} • Room ${r['room_number'] ?? val}';
                              selectedBedId = null;
                              selectedBedLabel = null;
                            });
                          },
                        ),
                      ),
                    ),

                    if (selectedRoomId != null) ...[
                      const SizedBox(height: 14),
                      const Text('Select Bed', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(12),
                            value: beds.any((b) => (b['bed_id'] is int ? b['bed_id'] as int : int.tryParse(b['bed_id']?.toString() ?? '')) == selectedBedId)
                                ? selectedBedId
                                : null,
                            hint: const Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('Choose bed...', style: TextStyle(fontSize: 13))),
                            items: beds.map((b) {
                              final id = b['bed_id'] is int ? b['bed_id'] as int : int.tryParse(b['bed_id']?.toString() ?? '') ?? 0;
                              final name = b['bed_name']?.toString() ?? 'Bed $id';
                              return DropdownMenuItem(value: id, child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              ));
                            }).toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              final b = beds.firstWhere((e) => (e['bed_id'] is int ? e['bed_id'] as int : int.tryParse(e['bed_id']?.toString() ?? '')) == val, orElse: () => {});
                              setModal(() {
                                selectedBedId = val;
                                selectedBedLabel = b['bed_name']?.toString();
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 20),
                  Row(children: [
                    if (student.isHostelStudent)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.red,
                            side: const BorderSide(color: AppTheme.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: saving ? null : () async {
                            if (student.id == null) return;
                            setModal(() => saving = true);
                            final res = await api.removeStudentHostel(student.id.toString());
                            if (!context.mounted) return;
                            if (!res.success) {
                              setModal(() => saving = false);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                backgroundColor: AppTheme.red,
                                content: Text(res.message.isNotEmpty ? res.message : 'Failed to remove hostel'),
                              ));
                              return;
                            }
                            await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                backgroundColor: AppTheme.orange,
                                content: Text('Student removed from hostel'),
                              ));
                            }
                          },
                          icon: const Icon(Icons.remove_circle_outline_rounded, size: 16),
                          label: const Text('Remove', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    if (student.isHostelStudent) const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: hostelColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: (saving || selectedRoomId == null || selectedBedId == null) ? null : () async {
                          if (student.id == null) return;
                          setModal(() => saving = true);
                          final res = await api.assignStudentHostel(
                            student.id.toString(),
                            roomId: selectedRoomId!,
                            bedId: selectedBedId!,
                          );
                          if (!context.mounted) return;
                          if (!res.success) {
                            setModal(() => saving = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              backgroundColor: AppTheme.red,
                              content: Text(res.message.isNotEmpty ? res.message : 'Failed to assign hostel'),
                            ));
                            return;
                          }
                          await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                          if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              backgroundColor: AppTheme.green,
                              content: Text('Added to hostel: ${selectedRoomLabel ?? ''} ${selectedBedLabel ?? ''}'.trim()),
                            ));
                          }
                        },
                        icon: saving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(saving ? 'Saving...' : 'Assign Hostel',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── SIBLING ASSIGN MODAL ──────────────────────────────────────────────────
  void _showAssignSiblingModal(BuildContext context, Student student) {
    final teacher = Provider.of<TeacherProvider>(context, listen: false);
    final localStudents = teacher.studentList.where((s) => s.id != student.id).toList();
    final searchCtrl = TextEditingController();
    String query = '';
    bool saving = false;
    bool searchingRemote = false;
    List<Student> remoteResults = [];
    final linkedIds = <int>{
      for (final sb in student.siblings)
        if ((sb.studentId ?? sb.id) != null) (sb.studentId ?? sb.id)!,
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          Future<void> runSearch(String value) async {
            setModal(() => query = value);
            final trimmed = value.trim();
            if (trimmed.length < 2) {
              setModal(() {
                remoteResults = [];
                searchingRemote = false;
              });
              return;
            }
            setModal(() => searchingRemote = true);
            final res = await ApiService().searchStudents(trimmed);
            if (!ctx.mounted) return;
            if (res.success && res.data != null) {
              final parsed = <Student>[];
              for (var i = 0; i < res.data!.length; i++) {
                final item = res.data![i];
                if (item is Map<String, dynamic>) {
                  parsed.add(Student.fromJson(item, i));
                } else if (item is Map) {
                  parsed.add(Student.fromJson(Map<String, dynamic>.from(item), i));
                }
              }
              setModal(() {
                remoteResults = parsed.where((s) => s.id != null && s.id != student.id).toList();
                searchingRemote = false;
              });
            } else {
              setModal(() => searchingRemote = false);
            }
          }

          final localMatches = localStudents.where((s) {
            if (query.isEmpty) return true;
            final q = query.toLowerCase();
            return s.name.toLowerCase().contains(q) ||
                s.rollNo.toLowerCase().contains(q) ||
                s.displayClassSection.toLowerCase().contains(q);
          }).toList();

          final seenIds = <int>{};
          final filtered = <Student>[];
          for (final s in [...localMatches, ...remoteResults]) {
            if (s.id != null) {
              if (!seenIds.add(s.id!)) continue;
            }
            filtered.add(s);
          }

          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                Row(children: [
                  Container(padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.people_alt_rounded, color: AppTheme.purple, size: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Link Sibling', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                    Text('For ${student.name}', style: const TextStyle(fontSize: 11, color: AppTheme.darkSubtext)),
                  ])),
                  IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(sheetCtx)),
                ]),
                const Divider(height: 16),
                TextField(
                  controller: searchCtrl,
                  onChanged: runSearch,
                  decoration: InputDecoration(
                    hintText: 'Search student by name or roll no...',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.grey),
                    suffixIcon: searchingRemote
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(child: Text(query.isEmpty ? 'No other students found' : 'No match for "$query"',
                          style: const TextStyle(color: AppTheme.grey, fontSize: 13)))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final s = filtered[i];
                            final alreadySibling = s.id != null && linkedIds.contains(s.id);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              leading: s.photoUrl != null && s.photoUrl!.isNotEmpty
                                  ? ClipOval(child: CachedNetworkImage(
                                      imageUrl: s.photoUrl!, width: 40, height: 40, fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => _avatarCircle(s)))
                                  : _avatarCircle(s),
                              title: Text(s.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                              subtitle: Text('${s.displayClassSection} • Roll #${s.rollNo}',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.grey)),
                              trailing: alreadySibling
                                  ? OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.red,
                                        side: BorderSide(color: AppTheme.red.withOpacity(0.5)),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(68, 30),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: saving ? null : () async {
                                        if (student.id == null || s.id == null) return;
                                        setModal(() => saving = true);
                                        final res = await ApiService().removeStudentSibling(student.id.toString(), s.id!);
                                        if (!context.mounted) return;
                                        if (!res.success) {
                                          setModal(() => saving = false);
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                            backgroundColor: AppTheme.red,
                                            content: Text(res.message.isNotEmpty ? res.message : 'Failed to unlink sibling'),
                                          ));
                                          return;
                                        }
                                        linkedIds.remove(s.id!);
                                        await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                                        if (ctx.mounted) setModal(() => saving = false);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                            backgroundColor: AppTheme.orange,
                                            content: Text('${s.name} unlinked from siblings'),
                                          ));
                                        }
                                      },
                                      icon: const Icon(Icons.link_off_rounded, size: 14),
                                      label: const Text('Unlink', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                    )
                                  : ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.purple,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        minimumSize: const Size(60, 30),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: saving ? null : () async {
                                        if (student.id == null || s.id == null) return;
                                        setModal(() => saving = true);
                                        final res = await ApiService().addStudentSibling(student.id.toString(), s.id!);
                                        if (!context.mounted) return;
                                        if (!res.success) {
                                          setModal(() => saving = false);
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                            backgroundColor: AppTheme.red,
                                            content: Text(res.message.isNotEmpty ? res.message : 'Failed to link sibling'),
                                          ));
                                          return;
                                        }
                                        linkedIds.add(s.id!);
                                        await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
                                        if (ctx.mounted) setModal(() => saving = false);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                            backgroundColor: AppTheme.green,
                                            content: Text('${s.name} linked as sibling'),
                                          ));
                                        }
                                      },
                                      child: const Text('Link', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                    ),
                            );
                          }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _avatarCircle(Student s) {
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [AppTheme.purple, AppTheme.purple.withOpacity(0.6)]),
      ),
      child: Center(child: Text(s.avatar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14))),
    );
  }

  Color _gradeColor(String g) {
    if (g.startsWith('A')) return AppTheme.green;
    if (g.startsWith('B')) return AppTheme.blue;
    if (g.startsWith('C')) return AppTheme.orange;
    return AppTheme.red;
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.darkSubtext),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkSubtext),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditStudentModal(BuildContext context, Student student) {
    final nameCtrl = TextEditingController(text: student.name);
    final rollCtrl = TextEditingController(text: student.rollNo);
    final addressCtrl = TextEditingController(text: student.address ?? '');
    final parentCtrl = TextEditingController(text: student.parentName);
    final parentPhoneCtrl = TextEditingController(text: student.parentPhone);
    final motherCtrl = TextEditingController(text: student.motherName ?? '');
    final motherPhoneCtrl = TextEditingController(text: student.motherPhone ?? '');

    String selectedGender = (student.gender != null && student.gender!.isNotEmpty)
        ? student.gender!.toLowerCase()
        : 'male';
    if (selectedGender != 'male' && selectedGender != 'female' && selectedGender != 'other') {
      selectedGender = 'male';
    }

    Uint8List? pickedImageBytes;
    String? pickedBase64Data;
    String? pickedFileName;
    bool photoRemoved = false;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          Future<void> pickImage(ImageSource source) async {
            try {
              final picker = ImagePicker();
              final picked = await picker.pickImage(
                source: source,
                maxWidth: 1024,
                maxHeight: 1024,
                imageQuality: 85,
              );
              if (picked != null) {
                final bytes = await picked.readAsBytes();
                final ext = picked.name.split('.').last.toLowerCase();
                final mime = (ext == 'png') ? 'image/png' : 'image/jpeg';
                final b64 = 'data:$mime;base64,${base64Encode(bytes)}';

                setModalState(() {
                  pickedImageBytes = bytes;
                  pickedBase64Data = b64;
                  pickedFileName = picked.name;
                  photoRemoved = false;
                });
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppTheme.red,
                    content: Text('Failed to pick image: $e'),
                  ),
                );
              }
            }
          }

          void showImageSourcePicker() {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              builder: (pickerCtx) => Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const Text(
                      'Select Student Photo',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.photo_library_rounded, color: AppTheme.primary),
                      ),
                      title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Select existing photo from device album', style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(pickerCtx);
                        pickImage(ImageSource.gallery);
                      },
                    ),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.green.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded, color: AppTheme.green),
                      ),
                      title: const Text('Take Photo with Camera', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Capture new photo right now', style: TextStyle(fontSize: 11)),
                      onTap: () {
                        Navigator.pop(pickerCtx);
                        pickImage(ImageSource.camera);
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.9,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.manage_accounts_rounded, color: AppTheme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit Student Details (विद्यार्थी सम्पादन)',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Class In-Charge Authority',
                              style: TextStyle(fontSize: 11, color: AppTheme.darkSubtext, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const Divider(height: 16),

                  // Avatar & Image Picker Controls
                  Center(
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.primary.withOpacity(0.35),
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: pickedImageBytes != null
                                    ? Image.memory(
                                        pickedImageBytes!,
                                        width: 96,
                                        height: 96,
                                        fit: BoxFit.cover,
                                      )
                                    : (!photoRemoved && student.photoUrl != null && student.photoUrl!.isNotEmpty)
                                        ? CachedNetworkImage(
                                            imageUrl: student.photoUrl!,
                                            width: 96,
                                            height: 96,
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) => const Center(
                                              child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              ),
                                            ),
                                            errorWidget: (_, __, ___) => Container(
                                              color: AppTheme.primary.withOpacity(0.1),
                                              child: Center(
                                                child: Text(
                                                  student.avatar,
                                                  style: const TextStyle(
                                                    color: AppTheme.primary,
                                                    fontSize: 26,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [AppTheme.primary, AppTheme.accent],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                student.avatar,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: showImageSourcePicker,
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark ? AppTheme.darkCard : Colors.white,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.photo_library_rounded, size: 15),
                              label: const Text('Gallery', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              onPressed: () => pickImage(ImageSource.gallery),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.camera_alt_rounded, size: 15),
                              label: const Text('Camera', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              onPressed: () => pickImage(ImageSource.camera),
                            ),
                            if (pickedImageBytes != null || (!photoRemoved && student.photoUrl != null && student.photoUrl!.isNotEmpty)) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.red, size: 20),
                                tooltip: 'Remove photo',
                                onPressed: () {
                                  setModalState(() {
                                    pickedImageBytes = null;
                                    pickedBase64Data = null;
                                    pickedFileName = null;
                                    photoRemoved = true;
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppTheme.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.green.withOpacity(0.25)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome_rounded, color: AppTheme.green, size: 14),
                              SizedBox(width: 6),
                              Text(
                                'Auto-converts to WebP for fast lightweight storage',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.green),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Roll No & Full Name
                  Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: rollCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Roll No',
                            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                            prefixIcon: const Icon(Icons.numbers_rounded, size: 16),
                            filled: true,
                            fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: nameCtrl,
                          decoration: InputDecoration(
                            labelText: 'Student Full Name *',
                            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                            prefixIcon: const Icon(Icons.person_rounded, size: 16),
                            filled: true,
                            fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Gender Selection
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gender',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              avatar: const Icon(Icons.male_rounded, size: 16),
                              label: const Center(child: Text('Male')),
                              selected: selectedGender == 'male',
                              selectedColor: AppTheme.blue.withOpacity(0.2),
                              onSelected: (val) {
                                if (val) setModalState(() => selectedGender = 'male');
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              avatar: const Icon(Icons.female_rounded, size: 16),
                              label: const Center(child: Text('Female')),
                              selected: selectedGender == 'female',
                              selectedColor: AppTheme.pink.withOpacity(0.2),
                              onSelected: (val) {
                                if (val) setModalState(() => selectedGender = 'female');
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              avatar: const Icon(Icons.transgender_rounded, size: 16),
                              label: const Center(child: Text('Other')),
                              selected: selectedGender == 'other',
                              selectedColor: AppTheme.purple.withOpacity(0.2),
                              onSelected: (val) {
                                if (val) setModalState(() => selectedGender = 'other');
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Residential Address
                  TextField(
                    controller: addressCtrl,
                    decoration: InputDecoration(
                      labelText: 'Current Address / Residence',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.location_on_outlined, size: 16),
                      hintText: 'e.g. Ward No. 3, Siraha, Nepal',
                      hintStyle: const TextStyle(fontSize: 11, color: AppTheme.grey),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Parent / Guardian Section
                  Row(
                    children: [
                      Icon(Icons.family_restroom_rounded, size: 18, color: AppTheme.primary.withOpacity(0.8)),
                      const SizedBox(width: 6),
                      const Text(
                        'Parent / Guardian Details',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Parent Name
                  TextField(
                    controller: parentCtrl,
                    decoration: InputDecoration(
                      labelText: 'Parent / Guardian Full Name',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 16),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Parent Phone
                  TextField(
                    controller: parentPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Parent Mobile Phone',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.phone_rounded, size: 16),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Mother Name
                  TextField(
                    controller: motherCtrl,
                    decoration: InputDecoration(
                      labelText: 'Mother Name',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 16),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Mother Phone
                  TextField(
                    controller: motherPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Mother Mobile Phone',
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      prefixIcon: const Icon(Icons.phone_rounded, size: 16),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 3,
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              final newName = nameCtrl.text.trim();
                              final newRoll = rollCtrl.text.trim();
                              final newAddress = addressCtrl.text.trim();
                              final newParent = parentCtrl.text.trim();
                              final newParentPhone = parentPhoneCtrl.text.trim();
                              final newMother = motherCtrl.text.trim();
                              final newMotherPhone = motherPhoneCtrl.text.trim();

                              if (newName.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please enter student name')),
                                );
                                return;
                              }

                              setModalState(() => isSaving = true);

                              try {
                                if (student.id != null) {
                                  final updatePayload = <String, dynamic>{
                                    'name': newName,
                                    'roll_no': newRoll,
                                    'gender': selectedGender,
                                    'address': newAddress,
                                    'parent_name': newParent,
                                    'parent_phone': newParentPhone,
                                    'father_name': newParent,
                                    'father_phone': newParentPhone,
                                    'mother_name': newMother,
                                    'mother_phone': newMotherPhone,
                                  };

                                  if (pickedBase64Data != null) {
                                    updatePayload['photo'] = pickedBase64Data;
                                    updatePayload['image'] = pickedBase64Data;
                                  } else if (photoRemoved) {
                                    updatePayload['photo'] = '';
                                    updatePayload['photo_url'] = '';
                                  }

                                  final res = await ApiService().updateStudent(
                                    student.id.toString(),
                                    updatePayload,
                                  );

                                  if (!res.success) {
                                    if (context.mounted) {
                                      setModalState(() => isSaving = false);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: AppTheme.red,
                                          content: Text(res.message.isNotEmpty ? res.message : 'Failed to update student.'),
                                        ),
                                      );
                                    }
                                    return;
                                  }
                                }

                                if (context.mounted) {
                                  final teacher = Provider.of<TeacherProvider>(context, listen: false);
                                  await teacher.fetchStudents();
                                  Navigator.pop(sheetCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppTheme.green,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      content: Row(
                                        children: [
                                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              pickedBase64Data != null
                                                  ? 'Student "$newName" details & WebP photo updated!'
                                                  : 'Student "$newName" details updated successfully!',
                                              style: const TextStyle(fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppTheme.red,
                                      content: Text('Error saving changes: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save_rounded, size: 18),
                      label: Text(
                        isSaving ? 'Saving Changes...' : 'Save Student Details',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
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
    final dynamic currentStudentId = (student as dynamic) is Student
        ? student.id
        : ((student as dynamic) is Map ? ((student as dynamic)['id'] ?? (student as dynamic)['student_id']) : null);
    final liveStudent = Provider.of<TeacherProvider>(context).studentList.firstWhere(
          (s) {
            final dynamic sid = (s as dynamic) is Student ? s.id : ((s as dynamic) is Map ? ((s as dynamic)['id'] ?? (s as dynamic)['student_id']) : null);
            return sid != null && currentStudentId != null && sid == currentStudentId;
          },
          orElse: () => student,
        );
    final color = _gradeColor(liveStudent.grade);
    return Scaffold(
      appBar: AppBar(
        title: Text(liveStudent.name),
        leading: CircleIconButton(
            icon: Icons.arrow_back_ios_new,
            onTap: () => Navigator.pop(context), size: 38),
        leadingWidth: 60,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, size: 24, color: AppTheme.primary),
            tooltip: 'Edit Student Details',
            onPressed: () => _showEditStudentModal(context, liveStudent),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(children: [
          GradientCard(
            colors: [color, color.withOpacity(0.6)],
            child: Row(children: [
              liveStudent.photoUrl != null && liveStudent.photoUrl!.isNotEmpty
                  ? ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: liveStudent.photoUrl!,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Colors.white24,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Colors.white24,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              liveStudent.avatar,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          liveStudent.avatar,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(liveStudent.name, style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Roll #${liveStudent.rollNo} • ${liveStudent.displayClassSection}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _StudentTypeBadge(student: liveStudent),
                const SizedBox(height: 8),
                Row(children: [
                  _InfoChip(label: 'GPA', value: liveStudent.gpa.toStringAsFixed(2)),
                  const SizedBox(width: 8),
                  _InfoChip(label: 'Attendance',
                      value: '${(liveStudent.attendance * 100).toInt()}%'),
                  const SizedBox(width: 8),
                  _InfoChip(label: 'Grade', value: liveStudent.grade),
                ]),
              ])),
            ]),
          ),
          const SizedBox(height: 16),

          // Student & Parent Details Card
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Student Information',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                      onPressed: () => _showEditStudentModal(context, liveStudent),
                      icon: const Icon(Icons.edit_rounded, size: 14, color: AppTheme.primary),
                      label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                    ),
                  ],
                ),
                const Divider(height: 14),
                _detailRow(Icons.numbers_rounded, 'Roll Number', liveStudent.rollNo),
                if (liveStudent.gender != null && liveStudent.gender!.isNotEmpty)
                  _detailRow(Icons.person_pin_rounded, 'Gender', liveStudent.gender!.toUpperCase()),
                if (liveStudent.phone != null && liveStudent.phone!.isNotEmpty)
                  _detailRow(Icons.phone_android_rounded, 'Student Phone', liveStudent.phone!),
                _detailRow(
                  Icons.email_outlined,
                  'Email / Gmail',
                  (liveStudent.email != null && liveStudent.email!.isNotEmpty) ? liveStudent.email! : 'Not set',
                ),
                if (liveStudent.address != null && liveStudent.address!.isNotEmpty)
                  _detailRow(Icons.location_on_outlined, 'Residence', liveStudent.address!),
                const SizedBox(height: 8),
                const Text(
                  'Parent / Guardian',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.darkSubtext),
                ),
                const SizedBox(height: 6),
                _detailRow(Icons.family_restroom_rounded, 'Guardian Name', liveStudent.parentName),
                _detailRow(Icons.phone_rounded, 'Guardian Phone', liveStudent.parentPhone),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Bus Section ────────────────────────────────────────────────────
          _BusSection(
            student: liveStudent,
            onAssign: () => _showAssignBusModal(context, liveStudent),
            onUnlink: () async {
              if (liveStudent.id == null) return;
              final res = await ApiService().removeStudentBus(liveStudent.id.toString());
              if (!context.mounted) return;
              if (!res.success) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  backgroundColor: AppTheme.red,
                  content: Text(res.message.isNotEmpty ? res.message : 'Failed to unlink bus'),
                ));
                return;
              }
              await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  backgroundColor: AppTheme.orange,
                  content: Text('Student unlinked from bus'),
                ));
              }
            },
          ),
          const SizedBox(height: 16),

          // ── Hostel Section ─────────────────────────────────────────────────
          _HostelSection(
            student: liveStudent,
            onAssign: () => _showAssignHostelModal(context, liveStudent),
            onUnlink: () async {
              if (liveStudent.id == null) return;
              final res = await ApiService().removeStudentHostel(liveStudent.id.toString());
              if (!context.mounted) return;
              if (!res.success) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  backgroundColor: AppTheme.red,
                  content: Text(res.message.isNotEmpty ? res.message : 'Failed to unlink hostel'),
                ));
                return;
              }
              await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  backgroundColor: AppTheme.orange,
                  content: Text('Student unlinked from hostel'),
                ));
              }
            },
          ),
          const SizedBox(height: 16),

          // ── Siblings Section ───────────────────────────────────────────────
          _SiblingsSection(
            student: liveStudent,
            onAddSibling: () => _showAssignSiblingModal(context, liveStudent),
            onRemoveSibling: (siblingId) async {
              if (liveStudent.id == null) return false;
              final res = await ApiService().removeStudentSibling(liveStudent.id.toString(), siblingId);
              if (!context.mounted) return false;
              if (!res.success) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  backgroundColor: AppTheme.red,
                  content: Text(res.message.isNotEmpty ? res.message : 'Failed to remove sibling link'),
                ));
                return false;
              }
              await Provider.of<TeacherProvider>(context, listen: false).fetchStudents();
              return true;
            },
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Performance Overview'),
          const SizedBox(height: 12),
          AppCard(child: Column(children: [
            _ProgressRow(label: 'Mathematics', value: 0.88, color: AppTheme.blue),
            const SizedBox(height: 12),
            _ProgressRow(label: 'Advanced Calculus', value: 0.75, color: AppTheme.purple),
            const SizedBox(height: 12),
            _ProgressRow(label: 'Statistics', value: 0.92, color: AppTheme.green),
          ])),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Recent Assignments'),
          const SizedBox(height: 12),
          ...Provider.of<TeacherProvider>(context).assignmentList.take(3).map((a) => AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                    color: Color(a.colorHex),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.assignment_outlined,
                    size: 20, color: AppTheme.dark),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700)),
                Text(a.dueDate, style: const TextStyle(
                    fontSize: 11, color: AppTheme.grey)),
              ])),
              PillBadge(label: 'Submitted',
                  color: AppTheme.green.withOpacity(0.1),
                  textColor: AppTheme.green),
            ]),
          )),
        ]),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label, value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.white24, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Text(value, style: const TextStyle(
            color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9)),
      ]),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _ProgressRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        Text('${(value * 100).toInt()}%',
            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 6),
        ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value,
          backgroundColor: color.withOpacity(0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 8,
        ),
      ),
    ]);
  }
}

// ── Student type badge chip ───────────────────────────────────────────────────
class _StudentTypeBadge extends StatelessWidget {
  final Student student;
  const _StudentTypeBadge({required this.student});

  @override
  Widget build(BuildContext context) {
    if (student.isHostelStudent) {
      return _badge(Icons.hotel_rounded, 'Hostel Student', const Color(0xFF7C3AED), const Color(0xFFEDE9FE));
    }
    if (student.isBusStudent) {
      return _badge(Icons.directions_bus_rounded, 'Bus Student', AppTheme.orange, AppTheme.orangeLight);
    }
    return _badge(Icons.home_rounded, 'Day Scholar', AppTheme.green, AppTheme.greenLight);
  }

  Widget _badge(IconData icon, String label, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg.withOpacity(0.9), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: fg),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
      ]),
    );
  }
}

// ── Bus Section widget ────────────────────────────────────────────────────────
class _BusSection extends StatelessWidget {
  final Student student;
  final VoidCallback onAssign;
  final Future<void> Function() onUnlink;
  const _BusSection({required this.student, required this.onAssign, required this.onUnlink});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: AppTheme.orange.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.directions_bus_rounded, color: AppTheme.orange, size: 18)),
          const SizedBox(width: 10),
          const Expanded(child: Text('Transport / Bus', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          if (student.isBusStudent)
            TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Unlink Bus', style: TextStyle(fontWeight: FontWeight.w800)),
                    content: Text('Remove ${student.name} from bus route "${student.busRoute ?? 'assigned route'}"?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Unlink', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await onUnlink();
                }
              },
              icon: const Icon(Icons.link_off_rounded, size: 14, color: AppTheme.red),
              label: const Text('Unlink', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.red)),
            ),
          TextButton.icon(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
            onPressed: onAssign,
            icon: Icon(student.isBusStudent ? Icons.edit_rounded : Icons.add_rounded, size: 14, color: AppTheme.orange),
            label: Text(student.isBusStudent ? 'Change' : 'Assign Bus',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.orange)),
          ),
        ]),
        const Divider(height: 14),
        if (!student.isBusStudent)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.grey),
              SizedBox(width: 8),
              Expanded(child: Text('No bus assigned. Tap "Assign Bus" to assign a route.',
                  style: TextStyle(fontSize: 12, color: AppTheme.grey))),
            ]),
          )
        else ...[
          _busRow(Icons.route_rounded, 'Route', student.busRoute ?? 'Unknown Route'),
          if (student.busStop != null && student.busStop!.isNotEmpty)
            _busRow(Icons.location_pin, 'Stop', student.busStop!),
          if (student.busRouteId != null)
            _busRow(Icons.tag_rounded, 'Route ID', '#${student.busRouteId}'),
        ],
      ]),
    );
  }

  Widget _busRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 15, color: AppTheme.orange),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkSubtext)),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

// ── Hostel Section widget ─────────────────────────────────────────────────────
class _HostelSection extends StatelessWidget {
  final Student student;
  final VoidCallback onAssign;
  final Future<void> Function() onUnlink;
  const _HostelSection({required this.student, required this.onAssign, required this.onUnlink});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const hostelColor = Color(0xFF7C3AED);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: hostelColor.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.hotel_rounded, color: hostelColor, size: 18)),
          const SizedBox(width: 10),
          const Expanded(child: Text('Hostel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          if (student.isHostelStudent)
            TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Unlink Hostel', style: TextStyle(fontWeight: FontWeight.w800)),
                    content: Text('Remove ${student.name} from hostel "${student.hostelName ?? 'Hostel'}"?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Unlink', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await onUnlink();
                }
              },
              icon: const Icon(Icons.link_off_rounded, size: 14, color: AppTheme.red),
              label: const Text('Unlink', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.red)),
            ),
          TextButton.icon(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
            onPressed: onAssign,
            icon: Icon(student.isHostelStudent ? Icons.edit_rounded : Icons.add_rounded, size: 14, color: hostelColor),
            label: Text(student.isHostelStudent ? 'Change' : 'Assign Hostel',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: hostelColor)),
          ),
        ]),
        const Divider(height: 14),
        if (!student.isHostelStudent)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.grey),
              SizedBox(width: 8),
              Expanded(child: Text('Not a hostel resident. Student lives outside campus.',
                  style: TextStyle(fontSize: 12, color: AppTheme.grey))),
            ]),
          )
        else ...[
          _hostelRow(Icons.apartment_rounded, 'Hostel', student.hostelName ?? 'Main Hostel'),
          if (student.hostelRoom != null && student.hostelRoom!.isNotEmpty)
            _hostelRow(Icons.meeting_room_rounded, 'Room', student.hostelRoom!),
          if (student.hostelId != null)
            _hostelRow(Icons.tag_rounded, 'Hostel ID', '#${student.hostelId}'),
        ],
      ]),
    );
  }

  Widget _hostelRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 15, color: const Color(0xFF7C3AED)),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkSubtext)),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

// ── Siblings Section widget ───────────────────────────────────────────────────
class _SiblingsSection extends StatelessWidget {
  final Student student;
  final VoidCallback onAddSibling;
  final Future<bool> Function(int siblingId) onRemoveSibling;
  const _SiblingsSection({
    required this.student,
    required this.onAddSibling,
    required this.onRemoveSibling,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final siblings = student.siblings;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.people_alt_rounded, color: AppTheme.purple, size: 18)),
          const SizedBox(width: 10),
          Expanded(child: Row(children: [
            const Text('Siblings', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            if (siblings.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: Text('${siblings.length}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.purple)),
              ),
          ])),
          TextButton.icon(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
            onPressed: onAddSibling,
            icon: const Icon(Icons.person_add_rounded, size: 14, color: AppTheme.purple),
            label: const Text('Link Sibling', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.purple)),
          ),
        ]),
        const Divider(height: 14),
        if (siblings.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.grey),
              SizedBox(width: 8),
              Expanded(child: Text('No siblings linked. Tap "Link Sibling" to add one.',
                  style: TextStyle(fontSize: 12, color: AppTheme.grey))),
            ]),
          )
        else
          ...siblings.map((sibling) => InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              final targetId = sibling.studentId ?? sibling.id;
              if (targetId == null) return;
              final list = Provider.of<TeacherProvider>(context, listen: false).studentList;
              final matched = list.where((s) => s.id == targetId).firstOrNull;
              if (matched != null) {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => StudentDetailScreen(student: matched),
                ));
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.purple.withOpacity(0.15)),
              ),
              child: Row(children: [
                sibling.photoUrl != null && sibling.photoUrl!.isNotEmpty
                    ? ClipOval(child: CachedNetworkImage(imageUrl: sibling.photoUrl!, width: 40, height: 40, fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _siblingAvatar(sibling)))
                    : _siblingAvatar(sibling),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(sibling.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  if (sibling.className != null || sibling.sectionName != null)
                    Text(
                      [sibling.className, sibling.sectionName].where((e) => e != null && e.isNotEmpty).join(' — '),
                      style: const TextStyle(fontSize: 11, color: AppTheme.grey),
                    ),
                  if (sibling.rollNo != null && sibling.rollNo!.isNotEmpty)
                    Text('Roll #${sibling.rollNo}', style: const TextStyle(fontSize: 11, color: AppTheme.grey)),
                ])),
                IconButton(
                  icon: const Icon(Icons.link_off_rounded, size: 18, color: AppTheme.red),
                  tooltip: 'Remove sibling link',
                  onPressed: () async {
                    final targetId = sibling.studentId ?? sibling.id;
                    if (targetId == null) return;
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Remove Sibling Link', style: TextStyle(fontWeight: FontWeight.w800)),
                        content: Text('Remove ${sibling.name} as a sibling of ${student.name}?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Remove', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      final removed = await onRemoveSibling(targetId);
                      if (removed && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(backgroundColor: AppTheme.orange, content: Text('Sibling link removed: ${sibling.name}')),
                        );
                      }
                    }
                  },
                ),
              ]),
            ),
          )),
      ]),
    );
  }

  Widget _siblingAvatar(StudentSibling s) {
    final initials = s.name.split(' ').where((e) => e.isNotEmpty).map((e) => e[0]).take(2).join();
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [AppTheme.purple, AppTheme.purple.withOpacity(0.6)]),
      ),
      child: Center(child: Text(initials.isNotEmpty ? initials : 'SB',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))),
    );
  }
}
