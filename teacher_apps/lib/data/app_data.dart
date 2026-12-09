import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TeacherClass {
  final String name, section, room, time, subject, period;
  final int students, colorHex, iconCode;
  final double avgGrade;
  final bool isOngoing;
  final int? id;
  final int? classId;
  final int? sectionId;
  final int? courseId;
  final bool isClassTeacher;

  int get studentsCount => students;

  const TeacherClass({
    required this.name,
    required this.section,
    required this.room,
    required this.time,
    required this.subject,
    int? students,
    int? studentsCount,
    this.colorHex = 0xFF0F4C81,
    this.iconCode = 0xe3e9,
    this.avgGrade = 3.6,
    this.period = 'Period 1',
    this.isOngoing = false,
    this.id,
    this.classId,
    this.sectionId,
    this.courseId,
    this.isClassTeacher = false,
  }) : students = students ?? studentsCount ?? 0;

  factory TeacherClass.fromJson(Map<String, dynamic> json, [int index = 0]) {
    final palette = [0xFFE0F2FE, 0xFFEDE9FE, 0xFFDCFCE7, 0xFFFEF3C7, 0xFFFFEDD5, 0xFFFCE7F3];
    final color = json['colorHex'] is int
        ? json['colorHex'] as int
        : palette[index % palette.length];

    final sec = json['section']?.toString() ??
        (json['class_name'] != null ? '${json['class_name']} — ${json['section_name'] ?? 'A'}' : 'Grade — Section');

    return TeacherClass(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      classId: json['class_id'] is int ? json['class_id'] : int.tryParse(json['class_id']?.toString() ?? ''),
      sectionId: json['section_id'] is int ? json['section_id'] : int.tryParse(json['section_id']?.toString() ?? ''),
      courseId: json['course_id'] is int ? json['course_id'] : int.tryParse(json['course_id']?.toString() ?? ''),
      name: json['name']?.toString() ?? json['subject']?.toString() ?? 'General Course',
      section: sec,
      room: json['room']?.toString() ?? 'Room ${101 + index}',
      time: json['time']?.toString() ?? () {
        final totalMin = 9 * 60 + (index * 45);
        final h = totalMin ~/ 60;
        final m = totalMin % 60;
        final amPm = h >= 12 ? 'PM' : 'AM';
        final displayH = h > 12 ? h - 12 : (h == 0 ? 12 : h);
        return '${displayH.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $amPm';
      }(),
      subject: json['subject']?.toString() ?? json['name']?.toString() ?? 'Subject',
      period: json['period']?.toString() ?? 'Period ${index + 1}',
      students: json['students'] is int
          ? json['students'] as int
          : (int.tryParse(json['students']?.toString() ?? '') ?? 0),
      colorHex: color,
      iconCode: json['iconCode'] is int ? json['iconCode'] as int : 0xe3e9,
      avgGrade: (json['avgGrade'] is num) ? (json['avgGrade'] as num).toDouble() : 3.6,
      isOngoing: json['isOngoing'] == true,
      isClassTeacher: json['is_class_teacher'] == true ||
          json['is_class_teacher'] == 1 ||
          json['is_class_teacher'] == '1' ||
          json['is_class_teacher'] == 'true',
    );
  }
}

/// Sibling entry stored inside a Student record
class StudentSibling {
  final int? id;
  final String name;
  final String? className;
  final String? sectionName;
  final String? rollNo;
  final String? photoUrl;
  final int? studentId;

  const StudentSibling({
    this.id,
    required this.name,
    this.className,
    this.sectionName,
    this.rollNo,
    this.photoUrl,
    this.studentId,
  });

  factory StudentSibling.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ??
        (json['first_name'] != null
            ? '${json['first_name']} ${json['last_name'] ?? ''}'.trim()
            : 'Sibling');
    String? rawPhoto = json['photo_url']?.toString() ?? json['photo']?.toString();
    if (rawPhoto != null && rawPhoto.isNotEmpty && !rawPhoto.startsWith('http')) {
      final baseOrigin = ApiService().baseUrl.replaceAll(RegExp(r'/api(/.*)?$'), '');
      rawPhoto = '$baseOrigin/storage/${rawPhoto.replaceFirst(RegExp(r'^/?storage/'), '').replaceFirst(RegExp(r'^/'), '')}';
    }
    return StudentSibling(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      studentId: json['student_id'] is int
          ? json['student_id']
          : int.tryParse(json['student_id']?.toString() ?? '') ??
              (json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '')),
      name: name,
      className: json['class_name']?.toString() ?? json['class']?.toString() ?? json['class_section']?.toString(),
      sectionName: json['section_name']?.toString() ?? json['section']?.toString(),
      rollNo: json['roll_no']?.toString(),
      photoUrl: rawPhoto,
    );
  }
}

class Student {
  final String name, grade, avatar, rollNo;
  final double gpa, attendance;
  final int rank;
  final int? id;
  final String? email;
  final String? phone;
  final int? sectionId;
  final int? classId;
  final String? className;
  final String? sectionName;
  final String? classSection;
  final String? photoUrl;
  final String? gender;
  final String? address;
  final String? birthday;
  final String? motherName;
  final String? motherPhone;
  final String? _parentName;
  final String? _parentPhone;

  // Transport / Bus
  final String? busRoute;
  final String? busStop;
  final int? busRouteId;
  final int? busStopId;

  // Hostel
  final String? hostelName;
  final String? hostelRoom;
  final int? hostelId;

  // Student type: 'day_scholar' | 'bus' | 'hostel'
  final String? studentType;

  // Siblings
  final List<StudentSibling> siblings;

  String get rollNumber => rollNo;
  double get attendanceRate => attendance;
  String get parentName => _parentName ?? 'Parent of $name';
  String get parentPhone => _parentPhone ?? '+977 9841000000';
  bool get isBusStudent =>
      studentType == 'bus' ||
      (busRoute != null && busRoute!.isNotEmpty) ||
      (busRouteId != null);
  bool get isHostelStudent =>
      studentType == 'hostel' ||
      (hostelName != null && hostelName!.isNotEmpty) ||
      (hostelId != null);
  bool get hasSiblings => siblings.isNotEmpty;

  String get displayClassSection {
    if (classSection != null && classSection!.isNotEmpty) return classSection!;
    if (className != null && sectionName != null) return '$className — $sectionName';
    if (className != null) return className!;
    return grade;
  }

  const Student({
    required this.name,
    required this.grade,
    required this.avatar,
    required this.gpa,
    required this.attendance,
    required this.rank,
    this.rollNo = '01',
    this.id,
    this.email,
    this.phone,
    this.sectionId,
    this.classId,
    this.className,
    this.sectionName,
    this.classSection,
    this.photoUrl,
    this.gender,
    this.address,
    this.birthday,
    this.motherName,
    this.motherPhone,
    String? parentName,
    String? parentPhone,
    this.busRoute,
    this.busStop,
    this.busRouteId,
    this.busStopId,
    this.hostelName,
    this.hostelRoom,
    this.hostelId,
    this.studentType,
    this.siblings = const [],
  })  : _parentName = parentName,
        _parentPhone = parentPhone;

  factory Student.fromJson(Map<String, dynamic> json, [int index = 0]) {
    final name = json['name']?.toString() ??
        (json['first_name'] != null ? '${json['first_name']} ${json['last_name'] ?? ''}'.trim() : 'Student ${index + 1}');
    final initials = name.split(' ').where((e) => e.isNotEmpty).map((e) => e[0]).take(2).join();

    final gpaVal = json['gpa'] is num
        ? (json['gpa'] as num).toDouble()
        : (double.tryParse(json['gpa']?.toString() ?? '') ?? 3.5);

    final attVal = json['attendance'] is num
        ? (json['attendance'] as num).toDouble()
        : (double.tryParse(json['attendance']?.toString() ?? '') ?? 0.95);

    final className = json['class_name']?.toString() ?? json['class']?.toString();
    final sectionName = json['section_name']?.toString() ?? json['section']?.toString();
    final rawGrade = json['grade']?.toString();
    final isGradeClass = rawGrade != null &&
        (rawGrade.contains('Class') ||
            rawGrade.contains('Grade') ||
            rawGrade.contains('-') ||
            rawGrade.contains('—') ||
            rawGrade.contains('UKG') ||
            rawGrade.contains('LKG') ||
            rawGrade.contains('Nursery'));

    final classSec = json['class_section']?.toString() ??
        (className != null && sectionName != null
            ? '$className — $sectionName'
            : (className ?? sectionName ?? (isGradeClass ? rawGrade : null)));

    final gradeStr = isGradeClass
        ? (gpaVal >= 3.6 ? 'A+' : (gpaVal >= 3.2 ? 'A' : (gpaVal >= 2.8 ? 'B+' : 'B')))
        : (rawGrade ?? (gpaVal >= 3.6 ? 'A+' : (gpaVal >= 3.2 ? 'A' : (gpaVal >= 2.8 ? 'B+' : 'B'))));

    String? rawPhoto = json['photo_url']?.toString() ?? json['avatar_url']?.toString() ?? json['photo']?.toString();
    if (rawPhoto != null && rawPhoto.isNotEmpty && !rawPhoto.startsWith('http')) {
      final baseOrigin = ApiService().baseUrl.replaceAll(RegExp(r'/api(/.*)?$'), '');
      rawPhoto = '$baseOrigin/storage/${rawPhoto.replaceFirst(RegExp(r'^/?storage/'), '').replaceFirst(RegExp(r'^/'), '')}';
    }

    // Parse siblings
    List<StudentSibling> siblingList = [];
    final rawSiblings = json['siblings'] ?? json['sibling_students'];
    if (rawSiblings is List) {
      for (final s in rawSiblings) {
        if (s is Map<String, dynamic>) {
          siblingList.add(StudentSibling.fromJson(s));
        } else if (s is Map) {
          siblingList.add(StudentSibling.fromJson(Map<String, dynamic>.from(s)));
        }
      }
    }

    // Bus info
    final busRoute = json['bus_route']?.toString() ??
        json['route_name']?.toString() ??
        (json['bus'] is Map ? (json['bus'] as Map)['route_name']?.toString() : null);
    final busStop = json['bus_stop']?.toString() ??
        json['stop_name']?.toString() ??
        (json['bus'] is Map ? (json['bus'] as Map)['stop_name']?.toString() : null);
    final busRouteId = json['bus_route_id'] is int
        ? json['bus_route_id'] as int
        : int.tryParse(json['bus_route_id']?.toString() ?? '');
    final busStopId = json['bus_stop_id'] is int
        ? json['bus_stop_id'] as int
        : int.tryParse(json['bus_stop_id']?.toString() ?? '');

    // Hostel info
    final hostelName = json['hostel_name']?.toString() ??
        (json['hostel'] is Map ? (json['hostel'] as Map)['name']?.toString() : null);
    final hostelRoom = json['hostel_room']?.toString() ??
        json['room_no']?.toString() ??
        (json['hostel'] is Map ? (json['hostel'] as Map)['room_no']?.toString() : null);
    final hostelId = json['hostel_id'] is int
        ? json['hostel_id'] as int
        : int.tryParse(json['hostel_id']?.toString() ?? '');

    // student_type: 'day_scholar' | 'bus' | 'hostel'
    String? studentType = json['student_type']?.toString() ?? json['type']?.toString();
    if (studentType == null || studentType.isEmpty) {
      if (hostelId != null || (hostelName != null && hostelName.isNotEmpty)) {
        studentType = 'hostel';
      } else if (busRouteId != null || (busRoute != null && busRoute.isNotEmpty)) {
        studentType = 'bus';
      }
    }

    return Student(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      name: name,
      grade: gradeStr,
      avatar: initials.isNotEmpty ? initials : 'ST',
      gpa: gpaVal,
      attendance: attVal > 1.0 ? attVal / 100.0 : attVal,
      rank: json['rank'] is int ? json['rank'] as int : (index + 1),
      rollNo: json['roll_no']?.toString() ?? sprintfRoll(index + 1),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      sectionId: json['section_id'] is int ? json['section_id'] : int.tryParse(json['section_id']?.toString() ?? ''),
      classId: json['class_id'] is int ? json['class_id'] : int.tryParse(json['class_id']?.toString() ?? ''),
      className: className,
      sectionName: sectionName,
      classSection: classSec,
      photoUrl: rawPhoto,
      gender: json['gender']?.toString(),
      address: json['address']?.toString() ?? json['current_address']?.toString(),
      birthday: json['birthday']?.toString() ?? json['date_of_birth']?.toString(),
      motherName: json['mother_name']?.toString(),
      motherPhone: json['mother_phone']?.toString(),
      parentName: json['parent_name']?.toString() ?? json['guardian_name']?.toString(),
      parentPhone: json['parent_phone']?.toString() ?? json['guardian_phone']?.toString() ?? json['phone']?.toString(),
      busRoute: busRoute,
      busStop: busStop,
      busRouteId: busRouteId,
      busStopId: busStopId,
      hostelName: hostelName,
      hostelRoom: hostelRoom,
      hostelId: hostelId,
      studentType: studentType,
      siblings: siblingList,
    );
  }

  static String sprintfRoll(int n) => n < 10 ? '0$n' : '$n';
}

class TeacherAssignment {
  final String title, subject, dueDate, classSection;
  final int submitted, total, colorHex;
  final int? id;

  const TeacherAssignment({
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.classSection,
    required this.submitted,
    required this.total,
    required this.colorHex,
    this.id,
  });

  factory TeacherAssignment.fromJson(Map<String, dynamic> json, [int index = 0]) {
    final palette = [0xFF2563EB, 0xFF7C3AED, 0xFF059669, 0xFFD97706, 0xFFDC2626];
    return TeacherAssignment(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title']?.toString() ?? 'Assignment',
      subject: json['subject']?.toString() ?? json['course_name']?.toString() ?? 'Course',
      dueDate: json['due_date']?.toString() ?? 'Upcoming',
      classSection: json['class_name']?.toString() ?? json['section']?.toString() ?? 'Class',
      submitted: json['submissions'] is int ? json['submissions'] as int : (int.tryParse(json['submissions']?.toString() ?? '') ?? 0),
      total: json['total'] is int ? json['total'] as int : (int.tryParse(json['total']?.toString() ?? '') ?? 25),
      colorHex: palette[index % palette.length],
    );
  }
}

class TeacherExam {
  final String subject, date, time, room, type, classSection;
  final int daysLeft, colorHex;
  final int? id;

  const TeacherExam({
    required this.subject,
    required this.date,
    required this.time,
    required this.room,
    required this.type,
    required this.classSection,
    required this.daysLeft,
    required this.colorHex,
    this.id,
  });

  factory TeacherExam.fromJson(Map<String, dynamic> json, [int index = 0]) {
    final palette = [0xFF2563EB, 0xFF7C3AED, 0xFF059669, 0xFFD97706, 0xFFDC2626];
    return TeacherExam(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      subject: json['subject']?.toString() ?? json['title']?.toString() ?? 'Exam',
      date: json['date_ad']?.toString() ?? json['date']?.toString() ?? 'Upcoming',
      time: json['time']?.toString() ?? '09:00 AM',
      room: json['room']?.toString() ?? 'Hall A',
      type: json['type']?.toString() ?? 'Terminal',
      classSection: json['class_name']?.toString() ?? json['section']?.toString() ?? 'Class',
      daysLeft: json['days_left'] is int ? json['days_left'] as int : 5,
      colorHex: palette[index % palette.length],
    );
  }
}

class AppNotification {
  final String title, body, time, type;
  final bool isRead;
  const AppNotification({
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    required this.isRead,
  });
}

class SchoolNotice {
  final String title, date, category, author;
  final bool isUrgent;
  const SchoolNotice({
    required this.title,
    required this.date,
    required this.category,
    required this.author,
    this.isUrgent = false,
  });
}

class AppData {
  static const List<TeacherClass> classes = [
    TeacherClass(
      name: 'Compulsory Mathematics',
      section: 'Grade 10 - A (Mt. Everest)',
      room: 'Room 101 (Block B)',
      time: '08:30 AM - 09:30 AM',
      subject: 'Mathematics',
      period: 'Period 1',
      students: 32,
      colorHex: 0xFFE0F2FE,
      iconCode: 0xe3e9,
      avgGrade: 3.6,
      isOngoing: true,
    ),
    TeacherClass(
      name: 'Opt. Mathematics',
      section: 'Grade 10 - B (Annapurna)',
      room: 'Room 104 (Block B)',
      time: '10:00 AM - 11:00 AM',
      subject: 'Mathematics',
      period: 'Period 3',
      students: 30,
      colorHex: 0xFFEDE9FE,
      iconCode: 0xe3e9,
      avgGrade: 3.4,
    ),
    TeacherClass(
      name: 'Higher Secondary Calculus',
      section: 'Grade 11 - Science A',
      room: 'Room 305 (Science Wing)',
      time: '01:00 PM - 02:00 PM',
      subject: 'Calculus',
      period: 'Period 5',
      students: 28,
      colorHex: 0xFFDCFCE7,
      iconCode: 0xe00c,
      avgGrade: 3.8,
    ),
    TeacherClass(
      name: 'Business Statistics',
      section: 'Grade 12 - Mgmt A',
      room: 'Room 201 (Block C)',
      time: '02:30 PM - 03:30 PM',
      subject: 'Statistics',
      period: 'Period 7',
      students: 25,
      colorHex: 0xFFFEF3C7,
      iconCode: 0xe3e9,
      avgGrade: 3.5,
    ),
  ];

  static const List<Student> students = [
    Student(name: 'Aayush Shrestha', grade: 'A+', avatar: 'AS', gpa: 4.0, attendance: 0.98, rank: 1, rollNo: '01', parentName: 'Hari Shrestha (Father)', parentPhone: '9841234567', className: 'Class 1', sectionName: 'A', classSection: 'Class 1 — A'),
    Student(name: 'Sneha Adhikari', grade: 'A+', avatar: 'SA', gpa: 3.95, attendance: 0.95, rank: 2, rollNo: '02', parentName: 'Gita Adhikari (Mother)', parentPhone: '9851098765', className: 'Class 1', sectionName: 'A', classSection: 'Class 1 — A'),
    Student(name: 'Bibek Thapa', grade: 'A', avatar: 'BT', gpa: 3.90, attendance: 0.92, rank: 3, rollNo: '03', parentName: 'Kamal Thapa (Father)', parentPhone: '9813456789', className: 'Class 1', sectionName: 'A', classSection: 'Class 1 — A'),
    Student(name: 'Prashant Karki', grade: 'A', avatar: 'PK', gpa: 3.85, attendance: 0.90, rank: 4, rollNo: '04', parentName: 'Sita Karki (Mother)', parentPhone: '9801234567', className: 'Class 1', sectionName: 'A', classSection: 'Class 1 — A'),
    Student(name: 'Pooja Sharma', grade: 'A', avatar: 'PS', gpa: 3.80, attendance: 0.88, rank: 5, rollNo: '05', parentName: 'Bishnu Sharma (Father)', parentPhone: '9849876543', className: 'Class 2', sectionName: 'A', classSection: 'Class 2 — A'),
    Student(name: 'Rohan Gurung', grade: 'A-', avatar: 'RG', gpa: 3.75, attendance: 0.85, rank: 6, rollNo: '06', parentName: 'Maya Gurung (Mother)', parentPhone: '9860123456', className: 'Class 2', sectionName: 'A', classSection: 'Class 2 — A'),
    Student(name: 'Anjali Tamang', grade: 'A-', avatar: 'AT', gpa: 3.72, attendance: 0.87, rank: 7, rollNo: '07', parentName: 'Dawa Tamang (Father)', parentPhone: '9818765432', className: 'Class 2', sectionName: 'A', classSection: 'Class 2 — A'),
    Student(name: 'Sujan Maharjan', grade: 'B+', avatar: 'SM', gpa: 3.68, attendance: 0.80, rank: 8, rollNo: '08', parentName: 'Krishna Maharjan (Father)', parentPhone: '9841876543', className: 'Class 2', sectionName: 'A', classSection: 'Class 2 — A'),
    Student(name: 'Bipana Rai', grade: 'B+', avatar: 'BR', gpa: 3.65, attendance: 0.82, rank: 9, rollNo: '09', parentName: 'Ramesh Rai (Father)', parentPhone: '9803456789', className: 'UKG', sectionName: 'C', classSection: 'UKG — C'),
    Student(name: 'Kushal Neupane', grade: 'B+', avatar: 'KN', gpa: 3.62, attendance: 0.78, rank: 10, rollNo: '10', parentName: 'Laxmi Neupane (Mother)', parentPhone: '9851123456', className: 'UKG', sectionName: 'C', classSection: 'UKG — C'),
    Student(name: 'Suman Dahal', grade: 'B', avatar: 'SD', gpa: 3.40, attendance: 0.75, rank: 11, rollNo: '11', parentName: 'Dipak Dahal (Father)', parentPhone: '9843210987', className: 'UKG', sectionName: 'C', classSection: 'UKG — C'),
    Student(name: 'Saroj Poudel', grade: 'B', avatar: 'SP', gpa: 3.30, attendance: 0.71, rank: 12, rollNo: '12', parentName: 'Prakash Poudel (Father)', parentPhone: '9861234567', className: 'UKG', sectionName: 'C', classSection: 'UKG — C'),
  ];

  static const List<TeacherAssignment> assignments = [
    TeacherAssignment(
      title: 'Coordinate Geometry Unit Test Paper',
      subject: 'Mathematics',
      dueDate: 'Asoj 12, 2081',
      classSection: 'Grade 10 - A',
      submitted: 28,
      total: 32,
      colorHex: 0xFFE0F2FE,
    ),
    TeacherAssignment(
      title: 'Probability & Statistics Dataset',
      subject: 'Statistics',
      dueDate: 'Asoj 15, 2081',
      classSection: 'Grade 12 - A',
      submitted: 15,
      total: 25,
      colorHex: 0xFFDCFCE7,
    ),
    TeacherAssignment(
      title: 'Trigonometry Heights & Distances',
      subject: 'Mathematics',
      dueDate: 'Asoj 18, 2081',
      classSection: 'Grade 10 - B',
      submitted: 30,
      total: 30,
      colorHex: 0xFFEDE9FE,
    ),
    TeacherAssignment(
      title: 'Derivatives & Limits Problem Set',
      subject: 'Calculus',
      dueDate: 'Asoj 20, 2081',
      classSection: 'Grade 11 - A',
      submitted: 10,
      total: 28,
      colorHex: 0xFFFEF3C7,
    ),
  ];

  static const List<TeacherExam> exams = [
    TeacherExam(
      subject: '1st Terminal Examination 2081',
      date: 'Asoj 25, 2081',
      time: '08:00 AM - 11:00 AM',
      room: 'Exam Hall 1 (Auditorium)',
      type: 'Terminal Exam',
      classSection: 'Grade 10 - A & B',
      daysLeft: 15,
      colorHex: 0xFFE0F2FE,
    ),
    TeacherExam(
      subject: 'Calculus Unit Assessment',
      date: 'Asoj 28, 2081',
      time: '11:30 AM',
      room: 'Room 305',
      type: 'Unit Test',
      classSection: 'Grade 11 - Science',
      daysLeft: 18,
      colorHex: 0xFFEDE9FE,
    ),
  ];

  static const List<SchoolNotice> notices = [
    SchoolNotice(
      title: 'First Terminal Examination 2081 Routine Released',
      date: 'Today, 08:30 AM',
      category: 'Exam Routine',
      author: 'Examination Dept',
      isUrgent: true,
    ),
    SchoolNotice(
      title: 'Emergency Staff Meeting today at 03:30 PM in Hall A',
      date: 'Today, 07:15 AM',
      category: 'Administration',
      author: 'Principal Office',
      isUrgent: true,
    ),
    SchoolNotice(
      title: 'Bada Dashain & Tihar Vacation Notice & Guidelines',
      date: 'Yesterday',
      category: 'General Notice',
      author: 'Administration',
    ),
  ];

  static const List<AppNotification> notifications = [
    AppNotification(
      title: 'Grihakarya Submissions',
      isRead: false,
      type: 'assignment',
      time: '25 min ago',
      body: '28/32 students submitted Coordinate Geometry Unit Test Paper.',
    ),
    AppNotification(
      title: 'Parent Consultation Request',
      isRead: false,
      type: 'meeting',
      time: '1 hour ago',
      body: 'Saroj Poudel\'s parent requested a discussion regarding mathematics progress.',
    ),
    AppNotification(
      title: 'Attendance Alert (Haziri)',
      isRead: false,
      type: 'attendance',
      time: '2 hours ago',
      body: 'Attendance for Grade 10-A is pending submission for 2nd period.',
    ),
    AppNotification(
      title: 'Salary Credited',
      isRead: true,
      type: 'salary',
      time: '1 day ago',
      body: 'Your salary for the month of Bhadra 2081 has been deposited.',
    ),
  ];

  static const List<Map<String, dynamic>> todaySchedule = [
    {
      'period': 'Period 1',
      'time': '08:30 - 09:30 AM',
      'class': 'Compulsory Mathematics',
      'section': 'Grade 10 - A (Mt. Everest)',
      'room': 'Room 101',
      'status': 'In Progress',
      'color': 0xFF2563EB,
      'colorHex': 0xFFE0F2FE,
    },
    {
      'period': 'Period 2',
      'time': '09:30 - 10:15 AM',
      'class': 'Teacher Office Hours / Mentorship',
      'section': 'Faculty Lounge',
      'room': 'Staff Room 2',
      'status': 'Upcoming',
      'color': 0xFF0D9488,
      'colorHex': 0xFFCCFBF1,
    },
    {
      'period': 'Period 3',
      'time': '10:30 - 11:30 AM',
      'class': 'Opt. Mathematics',
      'section': 'Grade 10 - B (Annapurna)',
      'room': 'Room 104',
      'status': 'Upcoming',
      'color': 0xFF7C3AED,
      'colorHex': 0xFFEDE9FE,
    },
    {
      'period': 'Break',
      'time': '11:30 - 12:15 PM',
      'class': 'Tiffin & Lunch Break 🥪',
      'section': 'Cafeteria & Ground',
      'room': 'Canteen',
      'status': 'Upcoming',
      'color': 0xFFEA580C,
      'colorHex': 0xFFFFEDD5,
    },
    {
      'period': 'Period 5',
      'time': '01:00 - 02:00 PM',
      'class': 'Higher Secondary Calculus',
      'section': 'Grade 11 - Science A',
      'room': 'Science Lab 3',
      'status': 'Upcoming',
      'color': 0xFF16A34A,
      'colorHex': 0xFFDCFCE7,
    },
  ];

  static const List<Map<String, dynamic>> teachingTips = [
    {'tip': 'Use practical Nepal curriculum real-world examples in geometry and mensuration.', 'icon': Icons.lightbulb_outline_rounded},
    {'tip': 'Continuous Assessment System (CAS) marks should be logged weekly for accuracy.', 'icon': Icons.fact_check_outlined},
    {'tip': 'Encourage active student problem solving on the interactive digital smart-board.', 'icon': Icons.psychology_outlined},
    {'tip': 'Provide constructive feedback within 48 hours to maximize student retention.', 'icon': Icons.feedback_outlined},
  ];
}
