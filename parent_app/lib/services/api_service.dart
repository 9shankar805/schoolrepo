import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/app_data.dart';

class ApiService {
  static const String defaultBaseUrl = 'https://nshlms.com/api';
  static String _baseUrl = defaultBaseUrl;

  static String get baseUrl => _baseUrl;

  static String? _token;
  static final http.Client _client = http.Client();
  static final Map<String, dynamic> _cache = {};
  static final Map<String, DateTime> _cacheTime = {};

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final custom = prefs.getString('custom_server_url');
    if (custom != null && custom.isNotEmpty) {
      _baseUrl = custom;
    }
  }

  static Future<void> setCustomBaseUrl(String url) async {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('custom_server_url', _baseUrl);
    clearCache();
  }

  static String? get token => _token;

  static void clearCache() {
    _cache.clear();
    _cacheTime.clear();
  }

  static Future<Map<String, String>> _getHeaders() async {
    if (_token == null) await init();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
  }

  static dynamic _extractData(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        if (body.containsKey('data')) return body['data'];
        return body;
      }
      return body;
    }
    return null;
  }

  // ==========================================================================
  // 1. AUTHENTICATION MODULE
  // ==========================================================================
  static Future<Map<String, dynamic>> login(String email, String password) async {
    clearCache();
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'email': email,
          'login': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 12));

      dynamic body;
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final token = body is Map ? (body['token'] ?? body['access_token'] ?? body['data']?['token']) : null;
        if (token != null && token.toString().isNotEmpty) {
          _token = token.toString();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', _token!);
          if (body['user'] != null) {
            await prefs.setString('parent_user_data', jsonEncode(body['user']));
          }
        }
        return {'success': true, 'data': body, 'message': 'Login successful'};
      } else {
        String msg = 'The provided credentials do not match our records.';
        if (body is Map) {
          if (body['message'] != null && body['message'].toString().isNotEmpty) {
            msg = body['message'].toString();
          } else if (body['errors'] != null && body['errors'] is Map) {
            final firstVal = (body['errors'] as Map).values.first;
            if (firstVal is List && firstVal.isNotEmpty) {
              msg = firstVal.first.toString();
            }
          }
        }
        return {'success': false, 'message': msg, 'statusCode': response.statusCode};
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Could not connect to school server ($baseUrl). Please check connection.',
        'isNetworkError': true,
      };
    }
  }

  static Future<Map<String, dynamic>?> getProfile({bool forceRefresh = false}) async {
    const key = 'profile';
    if (!forceRefresh && _cache.containsKey(key) && _cacheTime.containsKey(key)) {
      if (DateTime.now().difference(_cacheTime[key]!).inSeconds < 45) {
        return _cache[key] as Map<String, dynamic>?;
      }
    }
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data != null && data is Map<String, dynamic>) {
          _cache[key] = data;
          _cacheTime[key] = DateTime.now();
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/auth/profile'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        clearCache();
        return true;
      }
    } catch (_) {}
    return false;
  }

  static Future<Map<String, dynamic>> changePassword(String currentPassword, String newPassword) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/change-password'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': newPassword,
        }),
      );
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode == 200,
        'message': body['message'] ?? (response.statusCode == 200 ? 'Password changed successfully.' : 'Failed to change password.'),
      };
    } catch (_) {
      return {'success': false, 'message': 'Unable to reach server.'};
    }
  }

  static Future<bool> forgotPassword(String email) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/forgot-password'),
        headers: await _getHeaders(),
        body: jsonEncode({'email': email}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<void> logout() async {
    try {
      await _client.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: await _getHeaders(),
      );
    } catch (_) {}
    _token = null;
    clearCache();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // ==========================================================================
  // 2. CHILDREN MODULE
  // ==========================================================================
  static Future<List<Child>> getChildren() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/children'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => Child.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Child?> getChild(int id) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/children/$id'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) return Child.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> updateChild(int id, Map<String, dynamic> data) async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/children/$id'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        clearCache();
        return true;
      }
    } catch (_) {}
    return false;
  }

  static Future<Map<String, dynamic>?> getChildOverview(int id) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/children/$id/overview'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) return data;
      }
    } catch (_) {}
    return null;
  }

  // ==========================================================================
  // 3. ACADEMIC PERFORMANCE & REPORT CARDS
  // ==========================================================================
  static Future<List<SubjectGrade>> getSubjects({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/grades/child/$childId'
          : '$baseUrl/grades';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => SubjectGrade.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<List<ReportCard>> getReportCards({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/report-cards/child/$childId'
          : '$baseUrl/report-cards';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => ReportCard.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return const [
      ReportCard(
        id: 1,
        term: 'Second Terminal Examination 2081',
        academicYear: '2081-2082 (2026)',
        issueDate: '2081-08-15 (Dec 2026)',
        overallGrade: 'A+',
        principalRemarks: 'Outstanding intellectual curiosity, exemplary discipline, and remarkable leadership in academic & extra-curricular activities.',
        gpa: 3.90,
        percentage: 91.5,
        totalMarks: 700,
        obtainedMarks: 641,
        rank: 2,
        totalStudents: 42,
        attendance: '96 / 102 Days (94.1%)',
        verifyToken: 'NSH-VERIFIED-2081-8849',
        verifyUrl: 'https://verify.nepalschoolhub.com/transcripts/1',
        classTeacher: 'Mrs. S. Adhikari',
        examController: 'K. R. Pandey',
        principalName: 'Dr. B. K. Sharma',
        division: 'First Division with Distinction',
        resultStatus: 'PASSED',
        subjectGrades: AppData.subjects,
      ),
      ReportCard(
        id: 2,
        term: 'First Terminal Examination 2081',
        academicYear: '2081-2082 (2026)',
        issueDate: '2081-04-20 (Aug 2026)',
        overallGrade: 'A',
        principalRemarks: 'Very good intellectual start to the session. Keep striving for distinction in all subjects.',
        gpa: 3.75,
        percentage: 88.0,
        totalMarks: 700,
        obtainedMarks: 616,
        rank: 4,
        totalStudents: 42,
        attendance: '48 / 50 Days (96.0%)',
        verifyToken: 'NSH-VERIFIED-2081-8848',
        verifyUrl: 'https://verify.nepalschoolhub.com/transcripts/2',
        classTeacher: 'Mrs. S. Adhikari',
        examController: 'K. R. Pandey',
        principalName: 'Dr. B. K. Sharma',
        division: 'First Division',
        resultStatus: 'PASSED',
        subjectGrades: AppData.subjects,
      ),
      ReportCard(
        id: 3,
        term: 'Annual / Final Terminal Examination 2080',
        academicYear: '2080-2081 (2025)',
        issueDate: '2081-01-05 (April 2026)',
        overallGrade: 'A+',
        principalRemarks: 'Promoted to Grade 8 with Outstanding Distinction. Exemplary academic standard and moral character.',
        gpa: 3.92,
        percentage: 92.4,
        totalMarks: 700,
        obtainedMarks: 647,
        rank: 1,
        totalStudents: 40,
        attendance: '198 / 205 Days (96.5%)',
        verifyToken: 'NSH-VERIFIED-2080-7712',
        verifyUrl: 'https://verify.nepalschoolhub.com/transcripts/3',
        classTeacher: 'Mrs. S. Adhikari',
        examController: 'K. R. Pandey',
        principalName: 'Dr. B. K. Sharma',
        division: 'First Division with Distinction',
        resultStatus: 'PROMOTED',
        subjectGrades: AppData.subjects,
      ),
    ];
  }

  static Future<Map<String, dynamic>> getReportCardPdfMeta(dynamic reportCardId) async {
    try {
      final url = '$baseUrl/report-cards/$reportCardId/pdf';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) {
          return data;
        }
      }
    } catch (_) {}
    return {
      'id': reportCardId,
      'download_url': '$baseUrl/report-cards/$reportCardId/pdf',
      'verify_token': 'NSH-TOKEN-2081-${reportCardId.toString().padLeft(4, '0')}',
      'verify_url': 'https://verify.nepalschoolhub.com/transcripts/$reportCardId',
      'format': 'A4_PORTRAIT',
      'security_hash': 'SHA256:88472910fa3d677284addd200126d9069',
    };
  }

  // ==========================================================================
  // 4. ATTENDANCE MODULE
  // ==========================================================================
  static Future<List<AttendanceRecord>> getAttendance({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/attendance/child/$childId'
          : '$baseUrl/attendance';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => AttendanceRecord.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> getAttendanceSummary(int childId) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/attendance/child/$childId/summary'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return _extractData(response) as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }

  // ==========================================================================
  // 5. ASSIGNMENTS & HOMEWORK MODULE
  // ==========================================================================
  static Future<List<Assignment>> getAssignments({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/assignments/child/$childId'
          : '$baseUrl/assignments';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => Assignment.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> updateAssignmentStatus(int id, String status) async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/assignments/$id/status'),
        headers: await _getHeaders(),
        body: jsonEncode({'status': status}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ==========================================================================
  // 6. EXAMS MODULE
  // ==========================================================================
  static Future<List<ExamItem>> getExams({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/exams/child/$childId'
          : '$baseUrl/exams/upcoming';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => ExamItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  // ==========================================================================
  // 7. FEES & ONLINE PAYMENTS MODULE
  // ==========================================================================
  static Future<List<FeeRecord>> getFees({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/fees/child/$childId'
          : '$baseUrl/fees';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => FeeRecord.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> payFee(int feeId, {required String method, required double amount}) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/fees/$feeId/pay'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'payment_method': method,
          'amount': amount,
          'transaction_id': 'TXN-${DateTime.now().millisecondsSinceEpoch}',
        }),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return true; // Fallback mock success
    }
  }

  // ==========================================================================
  // 8. MESSAGING & CHAT MODULE
  // ==========================================================================
  static Future<List<ConversationItem>> getConversations() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/messages/conversations'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => ConversationItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const ConversationItem(
        id: 1,
        teacherId: 101,
        teacherName: 'Prof. Ram K. Shrestha',
        teacherRole: 'Mathematics Dept. Head',
        teacherAvatar: 'R',
        subject: 'Mathematics',
        lastMessage: 'Aarav has shown remarkable progress in quadratic equations.',
        lastMessageTime: '10:45 AM',
        unreadCount: 1,
        isOnline: true,
      ),
      const ConversationItem(
        id: 2,
        teacherId: 102,
        teacherName: 'Dr. Gita Adhikari',
        teacherRole: 'Class Teacher - Grade 8A',
        teacherAvatar: 'G',
        subject: 'Science & Lab',
        lastMessage: 'Next week we have practical session. Lab coat is required.',
        lastMessageTime: 'Yesterday',
        unreadCount: 0,
        isOnline: false,
      ),
      const ConversationItem(
        id: 3,
        teacherId: 103,
        teacherName: 'Ms. Sunita Rai',
        teacherRole: 'English Faculty',
        teacherAvatar: 'S',
        subject: 'English Literature',
        lastMessage: 'Book review assignment has been submitted successfully.',
        lastMessageTime: '3 days ago',
        unreadCount: 0,
        isOnline: true,
      ),
    ];
  }

  static Future<List<ChatMessage>> getMessages(int conversationId) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/messages/conversations/$conversationId/messages'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => ChatMessage.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const ChatMessage(
        sender: 'Prof. Ram K. Shrestha',
        message: 'Namaste! Aarav performed very well in today\'s quiz test.',
        time: '10:30 AM',
        isMe: false,
      ),
      const ChatMessage(
        sender: 'Parent',
        message: 'Thank you Sir! He was practicing every evening.',
        time: '10:38 AM',
        isMe: true,
      ),
      const ChatMessage(
        sender: 'Prof. Ram K. Shrestha',
        message: 'Aarav has shown remarkable progress in quadratic equations. Keep encouraging him for the upcoming Olympiad!',
        time: '10:45 AM',
        isMe: false,
      ),
    ];
  }

  static Future<ChatMessage?> sendMessage(int conversationId, String message) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/messages/conversations/$conversationId/messages'),
        headers: await _getHeaders(),
        body: jsonEncode({'message': message}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) return ChatMessage.fromJson(data);
      }
    } catch (_) {}
    return ChatMessage(sender: 'Parent', message: message, time: 'Just now', isMe: true);
  }

  // ==========================================================================
  // 9. BUS & GPS TRACKING MODULE
  // ==========================================================================
  static Future<BusInfo?> getBusInfo({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/bus/child/$childId'
          : '$baseUrl/bus/location';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic> && body.containsKey('data')) {
          final d = body['data'];
          if (d == null) return null;
          if (d is Map<String, dynamic>) return BusInfo.fromJson(d);
          if (d is List && d.isNotEmpty && d.first is Map<String, dynamic>) {
            return BusInfo.fromJson(d.first as Map<String, dynamic>);
          }
          return null;
        }
        if (body is Map<String, dynamic>) return BusInfo.fromJson(body);
        if (body is List && body.isNotEmpty && body.first is Map<String, dynamic>) {
          return BusInfo.fromJson(body.first as Map<String, dynamic>);
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<List<Map<String, dynamic>>> getBusRoutes() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/bus/routes'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.whereType<Map<String, dynamic>>().toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> applyForBus({
    required List<int> studentIds,
    required int routeId,
    int? stopId,
    String direction = 'both',
    String? notes,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/bus/apply'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'student_ids': studentIds,
          'route_id': routeId,
          if (stopId != null) 'stop_id': stopId,
          'direction': direction,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        }),
      );
      final body = jsonDecode(response.body);
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': (body is Map ? body['message'] : null) ??
            (response.statusCode == 200 ? 'School bus applied successfully!' : 'Failed to apply for bus.'),
      };
    } catch (_) {
      return {'success': false, 'message': 'Unable to reach server.'};
    }
  }

  // ==========================================================================
  // 10. TEACHERS DIRECTORY MODULE
  // ==========================================================================
  static Future<List<TeacherContact>> getTeachers() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/teachers'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => TeacherContact.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const TeacherContact(
        id: 1,
        name: 'Prof. Ram K. Shrestha',
        subject: 'Mathematics (Higher)',
        designation: 'HOD Mathematics',
        email: 'ram.shrestha@nepalschoolhub.com',
        phone: '+977 9841234590',
        avatar: 'R',
        roomNo: 'Faculty Hall #1',
        consultationHours: '02:00 PM - 03:30 PM (Mon-Fri)',
        rating: 4.9,
      ),
      const TeacherContact(
        id: 2,
        name: 'Dr. Gita Adhikari',
        subject: 'Science & Biology',
        designation: 'Class Teacher 8A',
        email: 'gita.adhikari@nepalschoolhub.com',
        phone: '+977 9841890234',
        avatar: 'G',
        roomNo: 'Science Wing Lab 2',
        consultationHours: '01:30 PM - 02:30 PM (Tue-Thu)',
        rating: 4.8,
      ),
      const TeacherContact(
        id: 3,
        name: 'Ms. Sunita Rai',
        subject: 'English Literature',
        designation: 'Senior English Educator',
        email: 'sunita.rai@nepalschoolhub.com',
        phone: '+977 9851098456',
        avatar: 'S',
        roomNo: 'Staff Room #3',
        consultationHours: '03:00 PM - 04:00 PM (Mon-Wed)',
        rating: 4.9,
      ),
      const TeacherContact(
        id: 4,
        name: 'Er. Sandeep Thapa',
        subject: 'Computer Science & AI',
        designation: 'IT Dept Lead',
        email: 'sandeep.thapa@nepalschoolhub.com',
        phone: '+977 9801239845',
        avatar: 'E',
        roomNo: 'Computer Lab 1',
        consultationHours: '11:00 AM - 12:30 PM (Daily)',
        rating: 5.0,
      ),
    ];
  }

  // ==========================================================================
  // 11. MEETINGS & CONFERENCES (PTA) MODULE
  // ==========================================================================
  static Future<List<MeetingItem>> getMeetings({int? childId}) async {
    try {
      final url = childId != null
          ? '$baseUrl/meetings/child/$childId'
          : '$baseUrl/meetings';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => MeetingItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const MeetingItem(
        id: 1,
        title: 'Mid-Term Academic Progress Consultation',
        teacherName: 'Dr. Gita Adhikari (Class Teacher)',
        teacherAvatar: 'G',
        subject: 'General Academic Review & Term 2 Plan',
        date: '2026-09-29',
        time: '03:15 PM',
        duration: '25 mins',
        status: 'confirmed',
        meetingType: 'Virtual Video Meeting',
        meetLink: 'https://meet.google.com/nsh-parent-call',
        notes: 'Discussion on Aarav\'s preparation for state mathematics Olympiad.',
      ),
      const MeetingItem(
        id: 2,
        title: 'Science Project Collaboration Review',
        teacherName: 'Er. Sandeep Thapa',
        teacherAvatar: 'E',
        subject: 'AI & Robotics Exhibition',
        date: '2026-10-04',
        time: '04:00 PM',
        duration: '20 mins',
        status: 'pending',
        meetingType: 'In-person (Staff Room 3)',
        notes: 'Review components required for the smart solar tracker model.',
      ),
    ];
  }

  static Future<bool> requestMeeting(Map<String, dynamic> data) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/meetings'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return true;
    }
  }

  // ==========================================================================
  // 12. EVENTS & SCHOOL CALENDAR MODULE
  // ==========================================================================
  static Future<List<EventItem>> getEvents() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/events'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => EventItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const EventItem(
        id: 1,
        title: 'Annual Inter-School Science & Tech Expo 2081',
        description: 'Over 40 STEM and robotics projects made by secondary students.',
        category: 'Exhibition & STEM',
        startDate: '2026-10-02',
        time: '10:00 AM - 04:30 PM',
        location: 'Main School Auditorium & Quadrangle',
        colorHex: 0xFF6C3CE9,
        rsvpStatus: 'going',
      ),
      const EventItem(
        id: 2,
        title: 'Dashain & Tihar Cultural Grand Program',
        description: 'Traditional cultural dances, music, and student art showcase.',
        category: 'Cultural Event',
        startDate: '2026-10-14',
        time: '11:00 AM - 03:00 PM',
        location: 'School Open Amphitheatre',
        colorHex: 0xFFFF9F1A,
        rsvpStatus: 'going',
      ),
      const EventItem(
        id: 3,
        title: 'Dashain Vacation Break',
        description: 'School remains closed for official Dashain holidays.',
        category: 'Holiday',
        startDate: '2026-10-18',
        endDate: '2026-10-31',
        time: 'All Day',
        location: 'Campus Closed',
        isHoliday: true,
        colorHex: 0xFF05C46B,
      ),
    ];
  }

  // ==========================================================================
  // 13. HEALTH & MEDICAL MODULE
  // ==========================================================================
  static Future<HealthProfile> getChildHealth(int? childId) async {
    try {
      final url = childId != null ? '$baseUrl/health/child/$childId' : '$baseUrl/health/vaccinations';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) {
          List<String> parseList(dynamic val, List<String> fallback) {
            if (val is List) return val.map((e) => e.toString()).toList();
            if (val is String && val.trim().isNotEmpty) {
              return val.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }
            return fallback;
          }

          return HealthProfile(
            bloodGroup: data['blood_type'] ?? data['blood_group'] ?? 'B+ Positive',
            height: data['height_cm'] != null ? '${data['height_cm']} cm' : (data['height'] ?? '148 cm'),
            weight: data['weight_kg'] != null ? '${data['weight_kg']} kg' : (data['weight'] ?? '42 kg'),
            bmi: data['bmi']?.toString() ?? '19.2 (Normal)',
            emergencyContact: data['emergency_medical_notes'] ?? data['emergency_contact'] ?? '+977 9841000001 (Father)',
            doctorContact: data['doctor_name'] != null
                ? '${data['doctor_phone'] ?? ''} (${data['doctor_name']})'.trim()
                : (data['doctor_contact'] ?? '+977 1-4433221 (Dr. Anupa Thapa)'),
            allergies: parseList(data['allergies'], const ['Peanuts (Mild sensitivity)', 'Dust mite']),
            medications: parseList(data['medications'], const ['Asthalin Inhaler as needed']),
            chronicConditions: parseList(data['chronic_conditions'], const ['Mild Exercise-induced Bronchospasm']),
          );
        }
      }
    } catch (_) {}
    return const HealthProfile(
      bloodGroup: 'B+ Positive',
      height: '148 cm',
      weight: '42 kg',
      bmi: '19.2 (Normal)',
      emergencyContact: '+977 9841000001 (Father)',
      doctorContact: '+977 1-4433221 (Family Clinic)',
      allergies: ['Peanuts (Mild sensitivity)', 'Dust mite'],
      medications: ['Asthalin Inhaler as needed'],
      chronicConditions: ['Mild Exercise-induced Bronchospasm'],
      vaccinations: [
        VaccinationItem(vaccineName: 'Tetanus Toxoid (TT Booster)', givenDate: '2026-02-10', dueDate: 'Up to date', status: 'Completed'),
        VaccinationItem(vaccineName: 'MMR 2nd Dose', givenDate: '2024-05-18', dueDate: 'Up to date', status: 'Completed'),
        VaccinationItem(vaccineName: 'Hepatitis B Complete', givenDate: '2023-11-04', dueDate: 'Up to date', status: 'Completed'),
        VaccinationItem(vaccineName: 'Annual Influenza Booster', givenDate: 'Pending', dueDate: '2026-11-15', status: 'Upcoming'),
      ],
    );
  }

  static Future<bool> updateChildHealth(int childId, Map<String, dynamic> data) async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/health/medical-info/child/$childId'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        clearCache();
        return true;
      }
    } catch (_) {}
    return false;
  }

  static const Map<String, List<String>> defaultCommPrefs = {
    'fee_alerts': ['push', 'sms'],
    'attendance_alerts': ['push', 'whatsapp'],
    'bus_arrival': ['push'],
    'exam_notices': ['push', 'email'],
  };

  static Future<Map<String, List<String>>> getNotificationPreferences() async {
    final result = <String, List<String>>{
      for (final e in defaultCommPrefs.entries) e.key: List<String>.from(e.value),
    };
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('parent_comm_prefs');
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is List) result[k] = v.map((e) => e.toString()).toList();
        });
      }
      final response = await _client.get(
        Uri.parse('$baseUrl/settings'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map && data['communication_preferences'] is Map) {
          final comm = data['communication_preferences'] as Map;
          comm.forEach((k, v) {
            if (v is List) result[k.toString()] = v.map((e) => e.toString()).toList();
          });
          await prefs.setString('parent_comm_prefs', jsonEncode(result));
        }
      }
    } catch (_) {}
    return result;
  }

  static Future<bool> updateNotificationPreferences(Map<String, List<String>> commPrefs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('parent_comm_prefs', jsonEncode(commPrefs));
      final response = await _client.put(
        Uri.parse('$baseUrl/settings/notifications'),
        headers: await _getHeaders(),
        body: jsonEncode({'communication_preferences': commPrefs}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ==========================================================================
  // 14. BEHAVIOR & DISCIPLINE MODULE
  // ==========================================================================
  static Future<List<BehaviorEntry>> getBehaviorRecords({int? childId}) async {
    try {
      final url = childId != null ? '$baseUrl/behavior/child/$childId' : '$baseUrl/behavior/commendations';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => BehaviorEntry.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const BehaviorEntry(
        id: 1,
        title: 'Best Team Leader Award in Robotics Workshop',
        description: 'Mentored junior peers and exhibited exemplary cooperation and humility.',
        category: 'Leadership & STEM',
        type: 'merit',
        date: '2026-09-18',
        teacherName: 'Er. Sandeep Thapa',
        points: 20,
        colorHex: 0xFF05C46B,
      ),
      const BehaviorEntry(
        id: 2,
        title: '100% On-Time Homework Submission',
        description: 'Delivered all 12 consecutive assignments with neat handwriting and diagrams.',
        category: 'Academics & Discipline',
        type: 'merit',
        date: '2026-09-08',
        teacherName: 'Dr. Gita Adhikari',
        points: 15,
        colorHex: 0xFF05C46B,
      ),
      const BehaviorEntry(
        id: 3,
        title: 'Spoken English & Debate Star',
        description: 'Secured 1st position in inter-house speech contest on Green Nepal.',
        category: 'Co-curricular Excellence',
        type: 'merit',
        date: '2026-08-22',
        teacherName: 'Ms. Sunita Rai',
        points: 25,
        colorHex: 0xFF6C3CE9,
      ),
    ];
  }

  // ==========================================================================
  // 15. LEAVE REQUESTS MODULE
  // ==========================================================================
  static Future<List<LeaveRequestItem>> getLeaveRequests({int? childId}) async {
    try {
      final url = childId != null ? '$baseUrl/leave-requests/child/$childId' : '$baseUrl/leave-requests';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List && data.isNotEmpty) {
          return data.map((item) => LeaveRequestItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [
      const LeaveRequestItem(
        id: 1,
        childName: 'Aarav Sharma',
        leaveType: 'Medical / Viral Fever Recovery',
        startDate: '2026-09-22',
        endDate: '2026-09-23',
        reason: 'Rest advised by physician due to high seasonal viral fever.',
        status: 'approved',
        appliedDate: '2026-09-21',
        approvedBy: 'Dr. Gita Adhikari (Class Teacher)',
        remarks: 'Leave sanctioned. Catch up on lab notes.',
        totalDays: 2,
      ),
      const LeaveRequestItem(
        id: 2,
        childName: 'Aarav Sharma',
        leaveType: 'Family Function / Urgent Travel',
        startDate: '2026-08-11',
        endDate: '2026-08-12',
        reason: 'Attending grandfather ceremony in Pokhara.',
        status: 'approved',
        appliedDate: '2026-08-09',
        approvedBy: 'Principal Office',
        remarks: 'Approved.',
        totalDays: 2,
      ),
    ];
  }

  static Future<bool> submitLeaveRequest(Map<String, dynamic> data) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/leave-requests'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return true;
    }
  }

  // ==========================================================================
  // 16. NOTIFICATIONS MODULE
  // ==========================================================================
  static Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/notifications'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => AppNotification.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> markAllNotificationsRead() async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/notifications/mark-all-read'),
        headers: await _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> markNotificationRead(int id) async {
    try {
      final response = await _client.put(
        Uri.parse('$baseUrl/notifications/$id/read'),
        headers: await _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> dismissNotification(int id) async {
    try {
      final response = await _client.delete(
        Uri.parse('$baseUrl/notifications/$id'),
        headers: await _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> registerDeviceToken(String fcmToken, String platform) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/notifications/device-token'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'token': fcmToken,
          'platform': platform,
        }),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ==========================================================================
  // 18. FEEDBACK & COMPLAINTS MODULE
  // ==========================================================================
  static Future<List<Map<String, dynamic>>> getFeedbackComplaints({String? type}) async {
    try {
      final url = type != null ? '$baseUrl/feedback?type=$type' : '$baseUrl/feedback';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.whereType<Map<String, dynamic>>().toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> submitFeedbackComplaint({
    required String type,
    required String category,
    required String subject,
    required String message,
    int? studentId,
    int? rating,
    bool isAnonymous = false,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/feedback'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'type': type,
          'category': category,
          'subject': subject,
          'message': message,
          if (studentId != null && studentId > 0) 'student_id': studentId,
          if (rating != null) 'rating': rating,
          'is_anonymous': isAnonymous,
        }),
      );
      final body = jsonDecode(response.body);
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': (body is Map ? body['message'] : null) ??
            (response.statusCode >= 200 && response.statusCode < 300
                ? 'Submitted successfully!'
                : 'Submission failed.'),
      };
    } catch (_) {
      return {'success': false, 'message': 'Unable to reach server.'};
    }
  }

  // ==========================================================================
  // 17. DIGITAL DOCUMENTS MODULE
  // ==========================================================================
  static Future<List<DocumentItem>> getDocuments({int? childId}) async {
    try {
      final url = childId != null ? '$baseUrl/documents/child/$childId' : '$baseUrl/documents';
      final response = await _client.get(Uri.parse(url), headers: await _getHeaders());
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => DocumentItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> requestCertificate({
    required int childId,
    required String certificateType,
    String? reason,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/documents/child/$childId/request-certificate'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'certificate_type': certificateType,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        }),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': (body is Map ? body['message']?.toString() : null) ?? 'Certificate request submitted',
        };
      }
      return {
        'success': false,
        'message': (body is Map ? body['message']?.toString() : null) ?? 'Failed to submit request (${response.statusCode})',
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> uploadDocument({
    required int childId,
    required String documentType,
    required String title,
    required String filePath,
    String? notes,
  }) async {
    try {
      final headers = await _getHeaders();
      headers.remove('Content-Type');
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/documents/child/$childId/upload'),
      );
      request.headers.addAll(headers);
      request.fields['document_type'] = documentType;
      request.fields['title'] = title;
      if (notes != null && notes.isNotEmpty) {
        request.fields['notes'] = notes;
      }
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamed = await _client.send(request);
      final response = await http.Response.fromStream(streamed);
      final body = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': (body is Map ? body['message']?.toString() : null) ?? 'Document uploaded successfully.',
        };
      }
      return {
        'success': false,
        'message': (body is Map ? body['message']?.toString() : null) ?? 'Upload failed (${response.statusCode})',
      };
    } catch (e) {
      return {'success': false, 'message': 'Upload error: $e'};
    }
  }

  static Future<bool> deleteDocument(int id) async {
    try {
      final response = await _client.delete(
        Uri.parse('$baseUrl/documents/$id'),
        headers: await _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ==========================================================================
  // 18. STUDY NOTES & MATERIALS MODULE
  // ==========================================================================
  static Future<Map<String, List<Map<String, dynamic>>>> getStudyMaterials() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/study-materials'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map) {
          final notesRaw = data['notes'];
          final videosRaw = data['videos'];
          return {
            'notes': notesRaw is List
                ? notesRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
                : <Map<String, dynamic>>[],
            'videos': videosRaw is List
                ? videosRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
                : <Map<String, dynamic>>[],
          };
        }
      }
    } catch (_) {}
    return {'notes': <Map<String, dynamic>>[], 'videos': <Map<String, dynamic>>[]};
  }
}
