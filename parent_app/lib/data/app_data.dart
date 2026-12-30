import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// 1. CHILD & STUDENT PROFILE
// ---------------------------------------------------------------------------
class Child {
  final int? id;
  final int? schoolId;
  final String name, firstName, lastName, grade, section, avatar, photo, schoolName, schoolLogo;
  final String rollNo, admissionNo, bloodGroup, birthday, gender, email, phone, address;
  final String fatherName, fatherPhone, motherName, motherPhone, parentAddress;
  final double gpa, attendance;
  final int colorHex, rank;
  final Map<String, dynamic>? academicInfo;

  const Child({
    this.id,
    this.schoolId,
    required this.name,
    this.firstName = '',
    this.lastName = '',
    required this.grade,
    required this.section,
    required this.avatar,
    this.photo = '',
    required this.schoolName,
    this.schoolLogo = '',
    this.rollNo = '',
    this.admissionNo = '',
    this.bloodGroup = 'O+',
    this.birthday = '2012-05-14',
    this.gender = 'Male',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.fatherName = '',
    this.fatherPhone = '',
    this.motherName = '',
    this.motherPhone = '',
    this.parentAddress = '',
    required this.gpa,
    required this.attendance,
    required this.colorHex,
    required this.rank,
    this.academicInfo,
  });

  factory Child.fromJson(Map<String, dynamic> json) {
    String extractName() {
      if (json['name'] != null && json['name'].toString().isNotEmpty) return json['name'].toString();
      if (json['full_name'] != null && json['full_name'].toString().isNotEmpty) return json['full_name'].toString();
      if (json['student_name'] != null && json['student_name'].toString().isNotEmpty) return json['student_name'].toString();
      if (json['student'] is Map) {
        final s = json['student'];
        if (s['name'] != null && s['name'].toString().isNotEmpty) return s['name'].toString();
        if (s['full_name'] != null && s['full_name'].toString().isNotEmpty) return s['full_name'].toString();
      }
      if (json['user'] is Map) {
        final u = json['user'];
        if (u['name'] != null && u['name'].toString().isNotEmpty) return u['name'].toString();
      }
      final first = json['first_name']?.toString() ?? '';
      final last = json['last_name']?.toString() ?? '';
      final combined = '$first $last'.trim();
      return combined.isNotEmpty ? combined : 'Student';
    }

    String extractGrade() {
      if (json['academic_info'] is Map && json['academic_info']['class_name'] != null) {
        return json['academic_info']['class_name'].toString();
      }
      if (json['grade'] is Map) return (json['grade']['name'] ?? json['grade']['title'] ?? '').toString();
      if (json['class'] is Map) return (json['class']['name'] ?? json['class']['title'] ?? '').toString();
      if (json['student'] is Map && json['student']['class'] != null) {
        final c = json['student']['class'];
        if (c is Map) return (c['name'] ?? c['title'] ?? '').toString();
        return c.toString();
      }
      if (json['grade_name'] != null) return json['grade_name'].toString();
      if (json['class_name'] != null) return json['class_name'].toString();
      if (json['grade'] != null) return json['grade'].toString();
      if (json['class'] != null) return json['class'].toString();
      return '';
    }

    String extractSection() {
      if (json['academic_info'] is Map && json['academic_info']['section_name'] != null) {
        return json['academic_info']['section_name'].toString();
      }
      if (json['section'] is Map) return (json['section']['name'] ?? json['section']['title'] ?? '').toString();
      if (json['student'] is Map && json['student']['section'] != null) {
        final sec = json['student']['section'];
        if (sec is Map) return (sec['name'] ?? sec['title'] ?? '').toString();
        return sec.toString();
      }
      if (json['section_name'] != null) return json['section_name'].toString();
      if (json['section'] != null) return json['section'].toString();
      return '';
    }

    String extractSchool() {
      if (json['school'] is Map) return (json['school']['name'] ?? json['school']['title'] ?? '').toString();
      if (json['school_name'] != null) return json['school_name'].toString();
      if (json['school'] != null) return json['school'].toString();
      return 'Nepal School Hub';
    }

    String extractSchoolLogo() {
      final raw = json['school_logo']?.toString() ??
          (json['school'] is Map ? (json['school']['logo_url'] ?? json['school']['logo'])?.toString() : null) ??
          '';
      if (raw.isEmpty) return '';
      if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
      return 'https://nshlms.com/storage/${raw.replaceFirst(RegExp(r'^/+'), '')}';
    }

    String extractPhoto() {
      final raw = (json['photo'] ?? json['avatar_url'] ?? json['image'])?.toString().trim() ?? '';
      if (raw.isEmpty || raw == 'null') return '';
      if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
      final clean = raw.replaceFirst(RegExp(r'^/+'), '');
      if (clean.startsWith('storage/')) return 'https://nshlms.com/$clean';
      return 'https://nshlms.com/storage/$clean';
    }

    final name = extractName();
    final grade = extractGrade();
    final section = extractSection();
    final school = extractSchool();
    final schoolLogo = extractSchoolLogo();
    final photo = extractPhoto();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';

    final pInfo = json['parent_info'] is Map ? json['parent_info'] as Map : null;

    return Child(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      schoolId: int.tryParse((json['school_id'] ?? (json['school'] is Map ? json['school']['id'] : '') ?? '').toString()),
      name: name,
      firstName: json['first_name']?.toString() ?? (name.split(' ').isNotEmpty ? name.split(' ').first : ''),
      lastName: json['last_name']?.toString() ?? (name.split(' ').length > 1 ? name.split(' ').last : ''),
      grade: grade.isNotEmpty
          ? (RegExp(r'^\d+$').hasMatch(grade.trim()) ? 'Class ${grade.trim()}' : grade.trim())
          : '',
      section: section.isNotEmpty ? (section.toLowerCase().startsWith('section') ? section : 'Section $section') : '',
      avatar: initial,
      photo: photo,
      schoolName: school,
      schoolLogo: schoolLogo,
      rollNo: json['roll_no']?.toString() ?? json['roll_number']?.toString() ?? '',
      admissionNo: json['admission_no']?.toString() ?? '',
      bloodGroup: json['blood_type']?.toString() ?? json['blood_group']?.toString() ?? 'N/A',
      birthday: json['birthday']?.toString() ?? json['dob']?.toString() ?? 'N/A',
      gender: json['gender']?.toString() ?? 'N/A',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      fatherName: (json['father_name'] ?? pInfo?['father_name'] ?? '').toString(),
      fatherPhone: (json['father_phone'] ?? pInfo?['father_phone'] ?? '').toString(),
      motherName: (json['mother_name'] ?? pInfo?['mother_name'] ?? '').toString(),
      motherPhone: (json['mother_phone'] ?? pInfo?['mother_phone'] ?? '').toString(),
      parentAddress: (json['parent_address'] ?? pInfo?['parent_address'] ?? '').toString(),
      gpa: (json['gpa'] != null) ? (double.tryParse(json['gpa'].toString()) ?? 0.0) : 0.0,
      attendance: (json['attendance_percentage'] != null)
          ? ((double.tryParse(json['attendance_percentage'].toString()) ?? 0.0) / 100.0)
          : (json['attendance'] != null ? (double.tryParse(json['attendance'].toString()) ?? 0.0) : 0.0),
      colorHex: json['color_hex'] is int ? json['color_hex'] : 0xFF7475F9,
      rank: json['rank'] is int ? json['rank'] : (int.tryParse(json['rank']?.toString() ?? '') ?? 0),
      academicInfo: json['academic_info'] is Map<String, dynamic> ? json['academic_info'] : null,
    );
  }
}

// ---------------------------------------------------------------------------
// 2. ACADEMICS & REPORT CARDS
// ---------------------------------------------------------------------------
class SubjectGrade {
  final int? id;
  final String name, code, grade, teacher;
  final double score, maxScore, progress;
  final String remarks;
  final int colorHex, iconCode;
  final bool hasPractical;
  final double? thMarks, thFm, prMarks, prFm;

  const SubjectGrade({
    this.id,
    required this.name,
    this.code = '',
    required this.grade,
    required this.teacher,
    this.score = 88.0,
    this.maxScore = 100.0,
    required this.progress,
    this.remarks = 'Outstanding performance',
    required this.colorHex,
    required this.iconCode,
    this.hasPractical = false,
    this.thMarks,
    this.thFm,
    this.prMarks,
    this.prFm,
  });

  factory SubjectGrade.fromJson(Map<String, dynamic> json) {
    final sc = (json['score'] != null)
        ? (double.tryParse(json['score'].toString()) ?? 85.0)
        : (json['marks'] != null ? (double.tryParse(json['marks'].toString()) ?? 85.0) : 85.0);
    final maxSc = (json['max_score'] != null)
        ? (double.tryParse(json['max_score'].toString()) ?? 100.0)
        : 100.0;
    
    final rawSubject = json['subject'];
    final subName = (json['name'] ??
            json['subject_name'] ??
            (rawSubject is Map ? rawSubject['name'] : rawSubject) ??
            'Subject')
        .toString();
    final rawTeacher = json['teacher'];
    final teacherName = rawTeacher is Map
        ? (rawTeacher['name']?.toString() ?? 'Faculty Educator')
        : (rawTeacher?.toString() ?? json['teacher_name']?.toString() ?? 'Faculty Educator');
    final isPr = json['has_practical'] == true ||
        RegExp(r'(science|sci|physic|chem|bio|comput|hpe|health|vocat|art)', caseSensitive: false).hasMatch(subName);

    final thFm = isPr ? 75.0 : maxSc;
    final prFm = isPr ? 25.0 : 0.0;
    final prMarks = isPr ? (json['pr_marks'] != null ? double.tryParse(json['pr_marks'].toString()) : (sc * 0.25).clamp(0.0, 25.0)) : null;
    final thMarks = isPr ? (json['th_marks'] != null ? double.tryParse(json['th_marks'].toString()) : (sc - (prMarks ?? 0)).clamp(0.0, 75.0)) : sc;

    return SubjectGrade(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      name: subName,
      code: (json['code'] ?? json['subject_code'] ?? '').toString(),
      grade: (json['grade'] ?? json['marks_grade'] ?? json['letter_grade'] ?? '—').toString(),
      teacher: teacherName,
      score: sc,
      maxScore: maxSc,
      progress: (maxSc > 0) ? (sc / maxSc).clamp(0.0, 1.0) : 0.85,
      remarks: json['remarks'] ?? 'Consistent effort and high participation.',
      colorHex: json['color_hex'] ?? 0xFF6C3CE9,
      iconCode: json['icon_code'] ?? 0xe559,
      hasPractical: isPr,
      thMarks: thMarks,
      thFm: thFm,
      prMarks: prMarks,
      prFm: prFm,
    );
  }
}

class ReportCard {
  final int? id;
  final String term, academicYear, issueDate, overallGrade, principalRemarks;
  final double gpa, percentage;
  final int totalMarks, obtainedMarks, rank, totalStudents;
  final List<SubjectGrade> subjectGrades;
  final String attendance;
  final String verifyToken;
  final String verifyUrl;
  final String classTeacher;
  final String examController;
  final String principalName;
  final String division;
  final String resultStatus;

  const ReportCard({
    this.id,
    required this.term,
    required this.academicYear,
    required this.issueDate,
    required this.overallGrade,
    required this.principalRemarks,
    required this.gpa,
    required this.percentage,
    required this.totalMarks,
    required this.obtainedMarks,
    required this.rank,
    required this.totalStudents,
    required this.subjectGrades,
    this.attendance = '96 / 102 Days (94.1%)',
    this.verifyToken = 'NSH-VERIFIED-2081-8849',
    this.verifyUrl = 'https://verify.nepalschoolhub.com/transcripts/8849',
    this.classTeacher = 'Mrs. S. Adhikari',
    this.examController = 'K. R. Pandey',
    this.principalName = 'Dr. B. K. Sharma',
    this.division = 'First Division with Distinction',
    this.resultStatus = 'PASSED',
  });

  factory ReportCard.fromJson(Map<String, dynamic> json) {
    List<SubjectGrade> list = [];
    if (json['subjects'] is List) {
      list = (json['subjects'] as List).map((s) => SubjectGrade.fromJson(s as Map<String, dynamic>)).toList();
    } else if (json['marks'] is List) {
      list = (json['marks'] as List).map((s) => SubjectGrade.fromJson(s as Map<String, dynamic>)).toList();
    }
    int parseInt(dynamic val, int fallback) {
      if (val is int) return val;
      if (val is num) return val.round();
      if (val != null) return int.tryParse(val.toString()) ?? double.tryParse(val.toString())?.round() ?? fallback;
      return fallback;
    }

    return ReportCard(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      term: (json['term'] ?? json['exam_name'] ?? 'Terminal Examination').toString(),
      academicYear: (json['academic_year'] ?? '').toString(),
      issueDate: (json['issue_date'] ?? json['created_at'] ?? '').toString(),
      overallGrade: (json['overall_grade'] ?? json['grade'] ?? '—').toString(),
      principalRemarks: (json['principal_remarks'] ?? '').toString(),
      gpa: (json['gpa'] != null) ? (double.tryParse(json['gpa'].toString()) ?? 0.0) : 0.0,
      percentage: (json['percentage'] != null) ? (double.tryParse(json['percentage'].toString()) ?? 0.0) : 0.0,
      totalMarks: parseInt(json['total_marks'], 0),
      obtainedMarks: parseInt(json['obtained_marks'], 0),
      rank: parseInt(json['rank'], 0),
      totalStudents: parseInt(json['total_students'], 0),
      subjectGrades: list,
      attendance: (json['attendance'] ?? '—').toString(),
      verifyToken: (json['verify_token'] ?? 'NSH-VERIFIED').toString(),
      verifyUrl: (json['verify_url'] ?? 'https://verify.nepalschoolhub.com').toString(),
      classTeacher: (json['class_teacher'] ?? 'Class Teacher').toString(),
      examController: (json['exam_controller'] ?? 'Exam Controller').toString(),
      principalName: (json['principal_name'] ?? 'Principal').toString(),
      division: (json['division'] ?? '').toString(),
      resultStatus: (json['result_status'] ?? 'PASSED').toString(),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. ATTENDANCE
// ---------------------------------------------------------------------------
class AttendanceRecord {
  final int? id;
  final String subject, childName, date, status, checkInTime, checkOutTime, remarks;
  final int present, total, colorHex;

  const AttendanceRecord({
    this.id,
    required this.subject,
    required this.childName,
    this.date = 'Today',
    this.status = 'Present',
    this.checkInTime = '08:45 AM',
    this.checkOutTime = '03:30 PM',
    this.remarks = 'On time',
    required this.present,
    required this.total,
    required this.colorHex,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      subject: json['subject']?['name'] ?? json['subject'] ?? json['course']?['name'] ?? 'General Attendance',
      childName: json['child_name'] ?? json['student']?['name'] ?? 'Student',
      date: json['date'] ?? json['created_at'] ?? 'Today',
      status: json['status'] ?? 'Present',
      checkInTime: json['check_in_time'] ?? json['time_in'] ?? '08:45 AM',
      checkOutTime: json['check_out_time'] ?? json['time_out'] ?? '03:30 PM',
      remarks: json['remarks'] ?? 'Present via RFID Gate Terminal',
      present: json['present_days'] ?? json['present'] ?? 22,
      total: json['total_days'] ?? json['total'] ?? 24,
      colorHex: json['color_hex'] ?? 0xFF05C46B,
    );
  }
}

// ---------------------------------------------------------------------------
// 4. ASSIGNMENTS & HOMEWORK
// ---------------------------------------------------------------------------
class Assignment {
  final int? id;
  final String title, subject, description, dueDate, assignedDate, priority, childName, status;
  final bool isCompleted;
  final int colorHex;
  final double? maxMarks, score;
  final String? attachmentUrl;

  const Assignment({
    this.id,
    required this.title,
    required this.subject,
    this.description = '',
    required this.dueDate,
    this.assignedDate = 'Yesterday',
    required this.isCompleted,
    required this.priority,
    required this.colorHex,
    required this.childName,
    this.status = 'pending',
    this.maxMarks,
    this.score,
    this.attachmentUrl,
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final comp = json['is_completed'] == true || json['status'] == 'completed' || json['status'] == 'submitted';
    return Assignment(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? json['name'] ?? 'Chapter Homework',
      subject: json['subject']?['name'] ?? json['course']?['name'] ?? json['subject'] ?? 'General Studies',
      description: json['description'] ?? json['instruction'] ?? 'Complete exercise questions 1 to 10 with step-by-step solutions.',
      dueDate: json['due_date'] ?? json['dueDate'] ?? 'Tomorrow, 5:00 PM',
      assignedDate: json['created_at'] ?? json['assigned_date'] ?? 'Yesterday',
      isCompleted: comp,
      priority: json['priority'] ?? 'medium',
      colorHex: json['color_hex'] ?? 0xFF6C3CE9,
      childName: json['child_name'] ?? json['child']?['name'] ?? 'Student',
      status: json['status'] ?? (comp ? 'completed' : 'pending'),
      maxMarks: (json['max_marks'] != null) ? double.tryParse(json['max_marks'].toString()) : 20.0,
      score: (json['score'] != null) ? double.tryParse(json['score'].toString()) : null,
      attachmentUrl: json['attachment'] ?? json['file_url'],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. EXAMS & ASSESSMENTS
// ---------------------------------------------------------------------------
class ExamItem {
  final int? id;
  final String subject, title, date, time, duration, room, type, childName, syllabus;
  final int daysLeft, totalMarks, passMarks, colorHex;

  const ExamItem({
    this.id,
    required this.subject,
    this.title = '',
    required this.date,
    required this.time,
    this.duration = '2 Hours',
    required this.room,
    required this.type,
    this.syllabus = 'Chapters 1 to 6 comprehensive',
    required this.daysLeft,
    this.totalMarks = 100,
    this.passMarks = 40,
    required this.colorHex,
    required this.childName,
  });

  factory ExamItem.fromJson(Map<String, dynamic> json) {
    final rawSubject = json['subject'];
    final rawCourse = json['course'];
    final subjectName = (json['course_name'] ??
            json['subject_name'] ??
            (rawCourse is Map ? (rawCourse['course_name'] ?? rawCourse['name']) : null) ??
            (rawSubject is Map ? rawSubject['name'] : rawSubject) ??
            json['exam_name'] ??
            'Examination')
        .toString();
    final dateStr = (json['date'] ?? json['start_date'] ?? json['exam_date'] ?? '').toString();
    int computedDaysLeft = 0;
    if (json['days_left'] != null) {
      computedDaysLeft = json['days_left'] is int
          ? json['days_left']
          : (int.tryParse(json['days_left'].toString()) ?? 0);
    } else if (dateStr.isNotEmpty) {
      final parsed = DateTime.tryParse(dateStr.split('T').first);
      if (parsed != null) {
        final diff = parsed.difference(DateTime.now()).inDays;
        computedDaysLeft = diff > 0 ? diff : 0;
      }
    }

    return ExamItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      subject: subjectName,
      title: (json['title'] ?? json['exam_name'] ?? json['name'] ?? 'Term Assessment').toString(),
      date: dateStr,
      time: (json['time'] ?? json['start_time'] ?? '').toString(),
      duration: (json['duration'] ?? '2h 30m').toString(),
      room: (json['room'] ?? json['hall'] ?? '').toString(),
      type: (json['type'] ?? json['exam_type'] ?? 'Examination').toString(),
      syllabus: (json['syllabus'] ?? '').toString(),
      daysLeft: computedDaysLeft,
      totalMarks: json['total_marks'] is int ? json['total_marks'] : (int.tryParse(json['total_marks']?.toString() ?? '') ?? 100),
      passMarks: json['pass_marks'] is int ? json['pass_marks'] : (int.tryParse(json['pass_marks']?.toString() ?? '') ?? 40),
      colorHex: json['color_hex'] ?? 0xFFFF9F1A,
      childName: (json['child_name'] ?? json['student']?['name'] ?? 'Student').toString(),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. FEES & INVOICES
// ---------------------------------------------------------------------------
class FeeRecord {
  final int? id;
  final String title, invoiceNumber, dueDate, paidDate, status, paymentMethod;
  final double amount, paidAmount, discount;
  final int colorHex;

  const FeeRecord({
    this.id,
    required this.title,
    this.invoiceNumber = 'INV-2026-0042',
    required this.dueDate,
    this.paidDate = '',
    required this.status,
    this.paymentMethod = 'Online / eSewa',
    required this.amount,
    this.paidAmount = 0.0,
    this.discount = 0.0,
    required this.colorHex,
  });

  double get dueAmount => (amount - paidAmount - discount).clamp(0.0, double.infinity);

  factory FeeRecord.fromJson(Map<String, dynamic> json) {
    final amt = (json['amount'] != null) ? (double.tryParse(json['amount'].toString()) ?? 0.0) : 0.0;
    final paid = (json['paid_amount'] != null) ? (double.tryParse(json['paid_amount'].toString()) ?? 0.0) : 0.0;
    final rawStat = (json['status']?.toString() ?? '').toLowerCase();
    final stat = rawStat == 'paid'
        ? 'paid'
        : (rawStat == 'unpaid' || rawStat == 'partial' || rawStat == 'overdue' || rawStat == 'due' || rawStat == 'pending')
            ? 'pending'
            : (paid >= amt && amt > 0 ? 'paid' : 'pending');

    return FeeRecord(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? json['fee_type'] ?? json['name'] ?? 'Monthly Tuition & Transport Fee',
      invoiceNumber: json['invoice_no'] ?? json['invoice_number'] ?? 'INV-2026-${json['id'] ?? '101'}',
      dueDate: json['due_date'] ?? 'End of Current Month',
      paidDate: json['paid_at'] ?? json['payment_date'] ?? '',
      status: stat,
      paymentMethod: json['payment_method'] ?? 'Khalti / eSewa / FonePay',
      amount: amt,
      paidAmount: paid,
      discount: (json['discount'] != null) ? (double.tryParse(json['discount'].toString()) ?? 0.0) : 0.0,
      colorHex: json['color_hex'] ?? 0xFF6C3CE9,
    );
  }
}

class ChildFeeSummary {
  final int id;
  final String name, className, sectionName, admissionNo, status;
  final double billed, paid, due;

  const ChildFeeSummary({
    required this.id,
    required this.name,
    this.className = '',
    this.sectionName = '',
    this.admissionNo = '',
    required this.billed,
    required this.paid,
    required this.due,
    required this.status,
  });

  factory ChildFeeSummary.fromJson(Map<String, dynamic> json) {
    return ChildFeeSummary(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? 'Student',
      className: json['class_name']?.toString() ?? '',
      sectionName: json['section_name']?.toString() ?? '',
      admissionNo: json['admission_no']?.toString() ?? '',
      billed: double.tryParse(json['billed']?.toString() ?? '0') ?? 0.0,
      paid: double.tryParse(json['paid']?.toString() ?? '0') ?? 0.0,
      due: double.tryParse(json['due']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'unpaid',
    );
  }
}

class FamilyFeeSummary {
  final String guardianName, guardianPhone;
  final bool siblingDiscountEligible;
  final int childrenCount;
  final double totalBilled, totalPaid, totalOutstanding;
  final List<ChildFeeSummary> children;

  const FamilyFeeSummary({
    required this.guardianName,
    this.guardianPhone = '',
    this.siblingDiscountEligible = false,
    this.childrenCount = 0,
    required this.totalBilled,
    required this.totalPaid,
    required this.totalOutstanding,
    this.children = const [],
  });

  factory FamilyFeeSummary.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'];
    return FamilyFeeSummary(
      guardianName: json['guardian_name']?.toString() ?? 'Guardian',
      guardianPhone: json['guardian_phone']?.toString() ?? '',
      siblingDiscountEligible: json['sibling_discount_eligible'] == true,
      childrenCount: json['children_count'] is int
          ? json['children_count']
          : int.tryParse(json['children_count']?.toString() ?? '0') ?? 0,
      totalBilled: double.tryParse(json['total_billed']?.toString() ?? '0') ?? 0.0,
      totalPaid: double.tryParse(json['total_paid']?.toString() ?? '0') ?? 0.0,
      totalOutstanding: double.tryParse(json['total_outstanding']?.toString() ?? '0') ?? 0.0,
      children: rawChildren is List
          ? rawChildren.whereType<Map>().map((e) => ChildFeeSummary.fromJson(Map<String, dynamic>.from(e))).toList()
          : const [],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. BUS & GPS TRACKING
// ---------------------------------------------------------------------------
class BusStopItem {
  final String name, arrivalTime, status;
  final bool isCompleted, isCurrent;

  const BusStopItem({
    required this.name,
    required this.arrivalTime,
    required this.status,
    this.isCompleted = false,
    this.isCurrent = false,
  });
}

class BusInfo {
  final int? id;
  final String busNumber, plateNumber, driverName, driverPhone, helperName, helperPhone;
  final String route, status, eta, currentStop, nextStop;
  final double lat, lng, speedKmh;
  final List<BusStopItem> stops;

  const BusInfo({
    this.id,
    required this.busNumber,
    this.plateNumber = 'BA 2 KHA 8492',
    required this.driverName,
    required this.driverPhone,
    this.helperName = 'Ram Bahadur',
    this.helperPhone = '+977 9801234568',
    required this.route,
    required this.status,
    required this.eta,
    this.currentStop = 'Koteshwor Chowk',
    this.nextStop = 'Baneshwor Terminal (Your Stop)',
    required this.lat,
    required this.lng,
    this.speedKmh = 36.5,
    this.stops = const [],
  });

  factory BusInfo.fromJson(Map<String, dynamic> json) {
    List<BusStopItem> stopItems = [];
    if (json['stops'] is List) {
      stopItems = (json['stops'] as List).map((s) => BusStopItem(
        name: s['name'] ?? s['stop_name'] ?? 'Bus Stop',
        arrivalTime: s['time'] ?? s['eta'] ?? '08:15 AM',
        status: s['status'] ?? 'Scheduled',
        isCompleted: s['is_completed'] == true,
        isCurrent: s['is_current'] == true,
      )).toList();
    }

    return BusInfo(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      busNumber: json['bus_number'] ?? json['bus'] ?? 'School Bus #14',
      plateNumber: json['plate_number'] ?? json['vehicle_number'] ?? 'BA 2 KHA 8492',
      driverName: json['driver_name'] ?? json['driver']?['name'] ?? 'Hari Shrestha',
      driverPhone: json['driver_phone'] ?? json['driver']?['phone'] ?? '+977 9841234567',
      helperName: json['helper_name'] ?? 'Bikash Tamang',
      helperPhone: json['helper_phone'] ?? '+977 9812345678',
      route: json['route_name'] ?? json['route'] ?? 'Route 4: Kalanki - Baneshwor - School',
      status: json['status'] ?? 'On Time & Moving',
      eta: json['eta'] ?? '8 mins',
      currentStop: json['current_stop'] ?? 'Minbhawan Bridge',
      nextStop: json['next_stop'] ?? 'School Gate (Drop Point)',
      lat: (json['latitude'] != null) ? (double.tryParse(json['latitude'].toString()) ?? 27.6915) : 27.6915,
      lng: (json['longitude'] != null) ? (double.tryParse(json['longitude'].toString()) ?? 85.3420) : 85.3420,
      speedKmh: (json['speed'] != null) ? (double.tryParse(json['speed'].toString()) ?? 34.0) : 34.0,
      stops: stopItems,
    );
  }
}

// ---------------------------------------------------------------------------
// 8. MESSAGES & DIRECT CHAT
// ---------------------------------------------------------------------------
class ConversationItem {
  final int id;
  final int teacherId;
  final String teacherName, teacherRole, teacherAvatar, subject, lastMessage, lastMessageTime;
  final int unreadCount;
  final bool isOnline;

  const ConversationItem({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    this.teacherRole = 'Subject Teacher',
    required this.teacherAvatar,
    required this.subject,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isOnline = true,
  });

  factory ConversationItem.fromJson(Map<String, dynamic> json) {
    return ConversationItem(
      id: json['id'] is int ? json['id'] : (int.tryParse(json['id']?.toString() ?? '') ?? 1),
      teacherId: json['teacher_id'] ?? json['teacher']?['id'] ?? 1,
      teacherName: json['teacher_name'] ?? json['teacher']?['name'] ?? 'Teacher',
      teacherRole: json['teacher_role'] ?? json['teacher']?['designation'] ?? 'Faculty Member',
      teacherAvatar: json['teacher_avatar'] ?? json['teacher']?['avatar'] ?? 'T',
      subject: json['subject'] ?? 'Mathematics',
      lastMessage: json['last_message'] ?? json['message'] ?? 'Please check the latest assignment instructions.',
      lastMessageTime: json['last_message_time'] ?? json['created_at'] ?? '10:45 AM',
      unreadCount: json['unread_count'] ?? json['unread'] ?? 0,
      isOnline: json['is_online'] ?? true,
    );
  }
}

class ChatMessage {
  final int? id;
  final String sender, message, time;
  final bool isMe;
  final String? attachmentUrl;

  const ChatMessage({
    this.id,
    required this.sender,
    required this.message,
    required this.time,
    required this.isMe,
    this.attachmentUrl,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawSender = json['sender'];
    final senderName = rawSender is Map
        ? (rawSender['name']?.toString() ?? 'User')
        : (rawSender?.toString() ?? json['sender_name']?.toString() ?? 'User');
    return ChatMessage(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      sender: senderName,
      message: (json['message'] ?? json['body'] ?? json['content'] ?? '').toString(),
      time: (json['created_at'] ?? json['time'] ?? 'Just now').toString(),
      isMe: json['is_me'] == true || json['is_me'] == 1 || json['sender_type'] == 'parent',
      attachmentUrl: (json['attachment'] ?? json['file_url'])?.toString(),
    );
  }
}

// ---------------------------------------------------------------------------
// 9. TEACHERS & CONTACTS
// ---------------------------------------------------------------------------
class TeacherContact {
  final int id;
  final String name, subject, designation, email, phone, avatar, roomNo, consultationHours;
  final double rating;
  final bool isAvailable;

  const TeacherContact({
    required this.id,
    required this.name,
    required this.subject,
    this.designation = 'Senior Teacher',
    required this.email,
    required this.phone,
    required this.avatar,
    this.roomNo = 'Staff Room #2',
    this.consultationHours = '02:00 PM - 03:30 PM (Mon-Fri)',
    this.rating = 4.9,
    this.isAvailable = true,
  });

  factory TeacherContact.fromJson(Map<String, dynamic> json) {
    return TeacherContact(
      id: json['id'] is int ? json['id'] : (int.tryParse(json['id']?.toString() ?? '') ?? 1),
      name: json['name'] ?? json['full_name'] ?? 'Faculty Member',
      subject: json['subject']?['name'] ?? json['subject_name'] ?? json['subject'] ?? 'Science & Tech',
      designation: json['designation'] ?? json['role'] ?? 'Senior Subject Teacher',
      email: json['email'] ?? 'teacher@nepalschoolhub.com',
      phone: json['phone'] ?? '+977 9851000000',
      avatar: json['avatar'] ?? json['photo'] ?? 'T',
      roomNo: json['room_no'] ?? json['room'] ?? 'Staff Room #3',
      consultationHours: json['consultation_hours'] ?? '02:00 PM - 03:30 PM',
      rating: (json['rating'] != null) ? (double.tryParse(json['rating'].toString()) ?? 4.9) : 4.9,
      isAvailable: json['is_available'] ?? true,
    );
  }
}

// ---------------------------------------------------------------------------
// 10. MEETINGS & CONFERENCES (PTA)
// ---------------------------------------------------------------------------
class MeetingItem {
  final int? id;
  final String title, teacherName, teacherAvatar, subject, date, time, duration, status, meetingType;
  final String? meetLink, notes, childName;

  const MeetingItem({
    this.id,
    required this.title,
    required this.teacherName,
    required this.teacherAvatar,
    required this.subject,
    required this.date,
    required this.time,
    this.duration = '25 mins',
    required this.status,
    this.meetingType = 'Video Call (Google Meet)',
    this.meetLink,
    this.notes,
    this.childName = 'Aarav Sharma',
  });

  factory MeetingItem.fromJson(Map<String, dynamic> json) {
    return MeetingItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: (json['title'] ?? json['purpose'] ?? 'Parent-Teacher Consultation').toString(),
      teacherName: (json['teacher']?['name'] ?? json['teacher_name'] ?? 'Class Teacher').toString(),
      teacherAvatar: (json['teacher']?['avatar'] ?? 'T').toString(),
      subject: (json['subject']?['name'] ?? json['subject'] ?? 'Faculty Consultation').toString(),
      date: (json['date'] ?? json['meeting_date'] ?? '').toString(),
      time: (json['time'] ?? json['start_time'] ?? '').toString(),
      duration: (json['duration'] ?? '25 mins').toString(),
      status: (json['status'] ?? 'pending').toString(),
      meetingType: (json['type'] ?? json['meeting_type'] ?? 'In-Person / Video').toString(),
      meetLink: json['meet_link'] ?? json['link'],
      notes: json['notes'] ?? json['agenda'],
      childName: (json['child_name'] ?? json['student']?['name'] ?? 'Student').toString(),
    );
  }
}

// ---------------------------------------------------------------------------
// 11. EVENTS & SCHOOL CALENDAR
// ---------------------------------------------------------------------------
class EventItem {
  final int? id;
  final String title, description, category, startDate, endDate, time, location;
  final bool isHoliday, isReminderSet;
  final String rsvpStatus; // 'going', 'interested', 'none'
  final int colorHex;

  const EventItem({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.startDate,
    this.endDate = '',
    required this.time,
    required this.location,
    this.isHoliday = false,
    this.isReminderSet = false,
    this.rsvpStatus = 'going',
    required this.colorHex,
  });

  factory EventItem.fromJson(Map<String, dynamic> json) {
    return EventItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? json['name'] ?? 'School Event',
      description: json['description'] ?? 'Annual inter-school cultural gathering and exhibition.',
      category: json['category'] ?? json['type'] ?? 'Academic',
      startDate: json['start_date'] ?? json['date'] ?? '2026-10-02',
      endDate: json['end_date'] ?? '',
      time: json['time'] ?? '10:00 AM - 04:00 PM',
      location: json['location'] ?? json['venue'] ?? 'Main School Auditorium',
      isHoliday: json['is_holiday'] == true || json['type'] == 'holiday',
      isReminderSet: json['reminder_set'] == true,
      rsvpStatus: json['rsvp_status'] ?? 'going',
      colorHex: json['color_hex'] ?? 0xFF00B894,
    );
  }
}

// ---------------------------------------------------------------------------
// 12. HEALTH & MEDICAL RECORDS
// ---------------------------------------------------------------------------
class VaccinationItem {
  final String vaccineName, givenDate, dueDate, doctorName, status;

  const VaccinationItem({
    required this.vaccineName,
    required this.givenDate,
    required this.dueDate,
    this.doctorName = 'School Medical Officer',
    required this.status,
  });

  factory VaccinationItem.fromJson(Map<String, dynamic> json) {
    return VaccinationItem(
      vaccineName: json['vaccine_name'] ?? json['name'] ?? 'Tetanus Toxoid Booster',
      givenDate: json['given_date'] ?? json['administered_at'] ?? '2026-02-10',
      dueDate: json['due_date'] ?? 'Up to date',
      doctorName: json['doctor_name'] ?? 'Dr. Anupa Thapa (MD)',
      status: json['status'] ?? 'Completed',
    );
  }
}

class HealthProfile {
  final String bloodGroup, height, weight, bmi, emergencyContact, doctorContact;
  final List<String> allergies, medications, chronicConditions;
  final List<VaccinationItem> vaccinations;

  const HealthProfile({
    this.bloodGroup = 'Not set',
    this.height = 'Not set',
    this.weight = 'Not set',
    this.bmi = 'Not set',
    this.emergencyContact = 'Not set',
    this.doctorContact = 'Not set',
    this.allergies = const [],
    this.medications = const [],
    this.chronicConditions = const [],
    this.vaccinations = const [],
  });
}

// ---------------------------------------------------------------------------
// 13. BEHAVIOR, MERITS & DISCIPLINE
// ---------------------------------------------------------------------------
class BehaviorEntry {
  final int? id;
  final String title, description, category, type, date, teacherName;
  final int points;
  final int colorHex;

  const BehaviorEntry({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type, // 'merit' or 'warning'
    required this.date,
    required this.teacherName,
    required this.points,
    required this.colorHex,
  });

  factory BehaviorEntry.fromJson(Map<String, dynamic> json) {
    final isMerit = (json['type'] == 'merit' || (json['points'] ?? 0) >= 0);
    return BehaviorEntry(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? (isMerit ? 'Excellence in Science Project' : 'Classroom Disruption Warning'),
      description: json['description'] ?? 'Displayed high leadership and team spirit in lab practicals.',
      category: json['category'] ?? (isMerit ? 'Leadership & Academics' : 'Discipline'),
      type: isMerit ? 'merit' : 'warning',
      date: json['date'] ?? json['created_at'] ?? '2026-09-20',
      teacherName: json['teacher_name'] ?? json['teacher']?['name'] ?? 'Mr. K. Sharma',
      points: json['points'] ?? (isMerit ? 15 : -5),
      colorHex: json['color_hex'] ?? (isMerit ? 0xFF05C46B : 0xFFFF3838),
    );
  }
}

// ---------------------------------------------------------------------------
// 14. LEAVE REQUESTS
// ---------------------------------------------------------------------------
class LeaveRequestItem {
  final int? id;
  final String childName, leaveType, startDate, endDate, reason, status, appliedDate, approvedBy, remarks;
  final int totalDays;

  const LeaveRequestItem({
    this.id,
    required this.childName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.status,
    required this.appliedDate,
    this.approvedBy = 'Class Teacher',
    this.remarks = 'Approved. Catch up on homework afterwards.',
    required this.totalDays,
  });

  factory LeaveRequestItem.fromJson(Map<String, dynamic> json) {
    final rawType = json['leave_type'] ?? json['leaveType'] ?? json['type'];
    final typeName = rawType is Map
        ? (rawType['name'] ?? rawType['title'] ?? 'Student Leave').toString()
        : (rawType?.toString() ?? 'Student Leave');
    final rawUser = json['user'] ?? json['student'];
    final cName = json['child_name']?.toString() ??
        (rawUser is Map
            ? ((rawUser['name'] ?? '${rawUser['first_name'] ?? ''} ${rawUser['last_name'] ?? ''}').toString().trim())
            : 'Student');
    return LeaveRequestItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      childName: cName.isNotEmpty ? cName : 'Student',
      leaveType: typeName.isNotEmpty ? typeName : 'Student Leave',
      startDate: (json['from_date'] ?? json['start_date'] ?? '').toString(),
      endDate: (json['to_date'] ?? json['end_date'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      appliedDate: (json['applied_at'] ?? json['created_at'] ?? '').toString(),
      approvedBy: (json['approved_by'] ?? 'Principal / Class Teacher').toString(),
      remarks: (json['admin_remarks'] ?? json['remarks'] ?? '').toString(),
      totalDays: json['total_days'] is int
          ? json['total_days']
          : (int.tryParse((json['total_days'] ?? json['days'] ?? '1').toString()) ?? 1),
    );
  }
}

// ---------------------------------------------------------------------------
// 15. NOTIFICATIONS
// ---------------------------------------------------------------------------
class AppNotification {
  final int? id;
  final String title, body, time, type, childName;
  final bool isRead;

  const AppNotification({
    this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    required this.isRead,
    required this.childName,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? 'Notification',
      body: json['body'] ?? json['message'] ?? '',
      time: json['time'] ?? json['created_at'] ?? 'Just now',
      type: json['type'] ?? 'general',
      isRead: json['is_read'] == true || json['read_at'] != null,
      childName: json['child_name'] ?? 'Student',
    );
  }
}

// ---------------------------------------------------------------------------
// 16. DIGITAL DOCUMENTS & VAULT
// ---------------------------------------------------------------------------
class DocumentItem {
  final int? id;
  final String title, type, fileSize, date, downloadUrl;
  final String recordKind, status, statusLabel, notes;
  final String? adminRemarks;
  final bool canDelete;

  const DocumentItem({
    this.id,
    required this.title,
    required this.type,
    required this.fileSize,
    required this.date,
    required this.downloadUrl,
    this.recordKind = 'student_document',
    this.status = '',
    this.statusLabel = '',
    this.notes = '',
    this.adminRemarks,
    this.canDelete = false,
  });

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    return DocumentItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] ?? json['name'] ?? 'Document File.pdf',
      type: json['type'] ?? json['mime_type'] ?? 'PDF',
      fileSize: json['size'] ?? json['file_size'] ?? '',
      date: json['date'] ?? json['created_at'] ?? '',
      downloadUrl: json['url'] ?? json['download_url'] ?? '',
      recordKind: json['record_kind']?.toString() ?? 'student_document',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      adminRemarks: json['admin_remarks']?.toString(),
      canDelete: json['can_delete'] == true,
    );
  }
}

// ---------------------------------------------------------------------------
// ICON HELPERS & STATIC MOCK DATA REPOSITORY
// ---------------------------------------------------------------------------
const _icons = <int, IconData>{
  0xe559: Icons.calculate_outlined,
  0xe40a: Icons.science_outlined,
  0xe3e9: Icons.menu_book_outlined,
  0xe00c: Icons.public_outlined,
  0xe3f4: Icons.computer_outlined,
  0xe335: Icons.palette_outlined,
  0xe566: Icons.fitness_center_outlined,
};

IconData subjectIcon(int code) => _icons[code] ?? Icons.book_outlined;

class AppData {
  static const List<Child> children = [
    Child(
      id: 1,
      name: 'Aarav Sharma',
      firstName: 'Aarav',
      lastName: 'Sharma',
      grade: 'Grade 8',
      section: 'Section A',
      avatar: 'A',
      schoolName: 'Nepal Model Secondary School',
      rollNo: '14',
      admissionNo: 'ADM-2026-089',
      bloodGroup: 'B+ Positive',
      birthday: '2012-05-14',
      gender: 'Male',
      gpa: 3.9,
      attendance: 0.94,
      colorHex: 0xFF6C3CE9,
      rank: 2,
    ),
    Child(
      id: 2,
      name: 'Ananya Sharma',
      firstName: 'Ananya',
      lastName: 'Sharma',
      grade: 'Grade 5',
      section: 'Section B',
      avatar: 'N',
      schoolName: 'Nepal Model Secondary School',
      rollNo: '08',
      admissionNo: 'ADM-2026-142',
      bloodGroup: 'O+ Positive',
      birthday: '2015-11-20',
      gender: 'Female',
      gpa: 3.8,
      attendance: 0.96,
      colorHex: 0xFF00D2D3,
      rank: 4,
    ),
  ];

  static const List<SubjectGrade> subjects = [
    SubjectGrade(
      name: 'Mathematics',
      code: 'MTH801',
      grade: 'A+',
      teacher: 'Prof. Ram K. Shrestha',
      score: 96.0,
      progress: 0.96,
      colorHex: 0xFF6C3CE9,
      iconCode: 0xe559,
    ),
    SubjectGrade(
      name: 'Science & Environment',
      code: 'SCI802',
      grade: 'A',
      teacher: 'Dr. Gita Adhikari',
      score: 91.0,
      progress: 0.91,
      colorHex: 0xFF00D2D3,
      iconCode: 0xe40a,
    ),
    SubjectGrade(
      name: 'English Literature',
      code: 'ENG803',
      grade: 'A',
      teacher: 'Ms. Sunita Rai',
      score: 89.0,
      progress: 0.89,
      colorHex: 0xFFFF9F1A,
      iconCode: 0xe3e9,
    ),
    SubjectGrade(
      name: 'Nepali Language',
      code: 'NEP804',
      grade: 'A+',
      teacher: 'Mr. Bimal Poudel',
      score: 94.0,
      progress: 0.94,
      colorHex: 0xFF05C46B,
      iconCode: 0xe00c,
    ),
    SubjectGrade(
      name: 'Computer Science & AI',
      code: 'CSC805',
      grade: 'A+',
      teacher: 'Er. Sandeep Thapa',
      score: 98.0,
      progress: 0.98,
      colorHex: 0xFF2E86DE,
      iconCode: 0xe3f4,
    ),
  ];

  static List<Assignment> assignments = [
    const Assignment(
      id: 1,
      title: 'Quadratic Equations Worksheet #4',
      subject: 'Mathematics',
      description: 'Solve questions 1 through 15 with graph plot for vertex.',
      dueDate: 'Tomorrow, 5:00 PM',
      isCompleted: false,
      priority: 'high',
      colorHex: 0xFF6C3CE9,
      childName: 'Aarav Sharma',
    ),
    const Assignment(
      id: 2,
      title: 'Photosynthesis Lab Observations',
      subject: 'Science',
      description: 'Submit chloroplast microscopic observation summary diagram.',
      dueDate: 'In 3 days',
      isCompleted: false,
      priority: 'medium',
      colorHex: 0xFF00D2D3,
      childName: 'Aarav Sharma',
    ),
    const Assignment(
      id: 3,
      title: 'Nepali Nibandha: Hamro Desh Nepal',
      subject: 'Nepali',
      description: 'Write a 300-word essay on cultural heritage of Nepal.',
      dueDate: 'Completed',
      isCompleted: true,
      priority: 'low',
      colorHex: 0xFF05C46B,
      childName: 'Aarav Sharma',
    ),
  ];

  static const List<ExamItem> exams = [
    ExamItem(
      id: 1,
      subject: 'Mathematics Final Term',
      date: '2026-10-05',
      time: '09:00 AM - 12:00 PM',
      room: 'Hall A - Seat 24',
      type: 'Second Term Examination',
      daysLeft: 9,
      colorHex: 0xFFFF9F1A,
      childName: 'Aarav Sharma',
    ),
    ExamItem(
      id: 2,
      subject: 'Science & Technology',
      date: '2026-10-07',
      time: '09:00 AM - 12:00 PM',
      room: 'Hall A - Seat 24',
      type: 'Second Term Examination',
      daysLeft: 11,
      colorHex: 0xFF00D2D3,
      childName: 'Aarav Sharma',
    ),
  ];

  static const List<AttendanceRecord> attendance = [
    AttendanceRecord(
      subject: 'Mathematics',
      childName: 'Aarav Sharma',
      present: 24,
      total: 25,
      colorHex: 0xFF05C46B,
    ),
    AttendanceRecord(
      subject: 'Science',
      childName: 'Aarav Sharma',
      present: 23,
      total: 25,
      colorHex: 0xFF05C46B,
    ),
    AttendanceRecord(
      subject: 'Computer Science',
      childName: 'Aarav Sharma',
      present: 25,
      total: 25,
      colorHex: 0xFF05C46B,
    ),
    AttendanceRecord(
      subject: 'English',
      childName: 'Aarav Sharma',
      present: 22,
      total: 25,
      colorHex: 0xFFFF9F1A,
    ),
  ];

  static const BusInfo busInfo = BusInfo(
    busNumber: 'Bus #14 (Route 4)',
    plateNumber: 'BA 2 KHA 8492',
    driverName: 'Hari Shrestha',
    driverPhone: '+977 9841234567',
    helperName: 'Bikash Tamang',
    helperPhone: '+977 9812345678',
    route: 'Kalanki - Baneshwor - School',
    status: 'On Time & Moving',
    eta: '6 mins',
    lat: 27.6915,
    lng: 85.3420,
    speedKmh: 38.0,
    stops: [
      BusStopItem(name: 'Kalanki Hub', arrivalTime: '07:45 AM', status: 'Passed', isCompleted: true),
      BusStopItem(name: 'Tripureshwor Chowk', arrivalTime: '08:05 AM', status: 'Passed', isCompleted: true),
      BusStopItem(name: 'Maitighar Mandala', arrivalTime: '08:20 AM', status: 'Passed', isCompleted: true),
      BusStopItem(name: 'Baneshwor Terminal (Your Stop)', arrivalTime: '08:32 AM', status: 'Approaching', isCurrent: true),
      BusStopItem(name: 'School Campus Gate', arrivalTime: '08:45 AM', status: 'Final Destination'),
    ],
  );

  static const List<FeeRecord> fees = [
    FeeRecord(
      id: 1,
      title: 'September 2026 Tuition & Lab Fee',
      invoiceNumber: 'INV-2026-0914',
      dueDate: '2026-09-30',
      status: 'pending',
      amount: 14500.0,
      paidAmount: 0.0,
      colorHex: 0xFFFF9F1A,
    ),
    FeeRecord(
      id: 2,
      title: 'August 2026 Monthly Tuition Fee',
      invoiceNumber: 'INV-2026-0810',
      dueDate: '2026-08-31',
      paidDate: '2026-08-25',
      status: 'paid',
      amount: 14500.0,
      paidAmount: 14500.0,
      colorHex: 0xFF05C46B,
    ),
    FeeRecord(
      id: 3,
      title: 'Annual Sports & Activity Kit Fee',
      invoiceNumber: 'INV-2026-0402',
      dueDate: '2026-05-15',
      paidDate: '2026-05-10',
      status: 'paid',
      amount: 6000.0,
      paidAmount: 6000.0,
      colorHex: 0xFF05C46B,
    ),
  ];

  static const List<AppNotification> notifications = [
    AppNotification(
      id: 1,
      title: 'Bus Approaching Your Stop',
      body: 'Bus #14 is 5 minutes away from Baneshwor Terminal.',
      time: '2m ago',
      type: 'bus',
      isRead: false,
      childName: 'Aarav Sharma',
    ),
    AppNotification(
      id: 2,
      title: 'Math Quiz Score Published',
      body: 'Aarav scored 96/100 (Grade A+) in Unit 4 Quiz.',
      time: '1h ago',
      type: 'grade',
      isRead: false,
      childName: 'Aarav Sharma',
    ),
    AppNotification(
      id: 3,
      title: 'September Fee Invoice Ready',
      body: 'Tuition invoice INV-2026-0914 due by end of month.',
      time: 'Yesterday',
      type: 'fee',
      isRead: true,
      childName: 'Aarav Sharma',
    ),
  ];

  static const List<Map<String, dynamic>> schedule = [
    {
      'time': '09:00 AM',
      'subject': 'Mathematics (Algebra II)',
      'teacher': 'Prof. Ram K. Shrestha',
      'room': 'Room 204',
      'duration': '45 mins',
      'colorHex': 0xFFEDE7F6,
    },
    {
      'time': '09:50 AM',
      'subject': 'Science & Lab Practicals',
      'teacher': 'Dr. Gita Adhikari',
      'room': 'Physics Lab 1',
      'duration': '45 mins',
      'colorHex': 0xFFE0F7FA,
    },
    {
      'time': '10:40 AM',
      'subject': 'English Literature',
      'teacher': 'Ms. Sunita Rai',
      'room': 'Room 204',
      'duration': '40 mins',
      'colorHex': 0xFFFFF3E0,
    },
    {
      'time': '11:45 AM',
      'subject': 'Computer Science & Python',
      'teacher': 'Er. Sandeep Thapa',
      'room': 'IT Lab 2',
      'duration': '50 mins',
      'colorHex': 0xFFE8F5E9,
    },
  ];
}
