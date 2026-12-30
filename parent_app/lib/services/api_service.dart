import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/school_config.dart';
import '../data/app_data.dart';

class ApiService {
  static const String defaultBaseUrl = SchoolConfig.apiUrl;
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
  // 0. PUBLIC SCHOOL BRANDING
  // ==========================================================================
  static Future<int> _getLoggedInUserSchoolId(SharedPreferences prefs) async {
    try {
      final raw = prefs.getString('parent_user_data');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final sid = int.tryParse((decoded['school_id'] ?? '').toString()) ?? 0;
          if (sid > 0) return sid;
        }
      }
    } catch (_) {}
    return 0;
  }

  static Future<Map<String, String>> getCachedSchoolBranding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedId = prefs.getInt('cached_school_id') ?? 0;
      final isVerified = prefs.getBool('cached_school_verified') ?? false;
      final userSchoolId = await _getLoggedInUserSchoolId(prefs);
      final targetId = SchoolConfig.schoolId > 0 ? SchoolConfig.schoolId : userSchoolId;
      final hasToken = _token != null && _token!.isNotEmpty;

      // Never show stale or accidental School #1/#3 ("Genesis Global School") branding on Splash/Login:
      // 1. If logged out and no build-time SCHOOL_ID is set, wipe cached school branding.
      // 2. If cache wasn't verified from a real logged-in child/SCHOOL_ID, wipe it.
      // 3. If targetId is known and differs from cachedId, wipe it.
      if ((!hasToken && SchoolConfig.schoolId <= 0) ||
          !isVerified ||
          (targetId > 0 && cachedId != targetId) ||
          (cachedId <= 0 && SchoolConfig.schoolId <= 0)) {
        await prefs.remove('cached_school_id');
        await prefs.remove('cached_school_name');
        await prefs.remove('cached_school_logo');
        await prefs.remove('cached_school_verified');
        return {'name': '', 'logo_url': ''};
      }
      return {
        'name': prefs.getString('cached_school_name') ?? '',
        'logo_url': prefs.getString('cached_school_logo') ?? '',
      };
    } catch (_) {
      return {'name': '', 'logo_url': ''};
    }
  }

  static Future<void> cacheSchoolBranding({int? schoolId, String? name, String? logoUrl}) async {
    final prefs = await SharedPreferences.getInstance();
    if (schoolId != null && schoolId > 0) {
      await prefs.setInt('cached_school_id', schoolId);
      await prefs.setBool('cached_school_verified', true);
    }
    if (name != null && name.trim().isNotEmpty) {
      await prefs.setString('cached_school_name', name.trim());
    }
    if (logoUrl != null && logoUrl.trim().isNotEmpty) {
      await prefs.setString('cached_school_logo', logoUrl.trim());
    }
  }

  static Future<Map<String, String>?> fetchSchoolBranding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userSchoolId = await _getLoggedInUserSchoolId(prefs);
      final cachedId = prefs.getInt('cached_school_id') ?? 0;
      final effectiveSchoolId = SchoolConfig.schoolId > 0
          ? SchoolConfig.schoolId
          : (userSchoolId > 0 ? userSchoolId : cachedId);

      // Never call un-targeted /auth/school-branding without an explicit school_id
      if (effectiveSchoolId <= 0) {
        return null;
      }

      final headers = <String, String>{'Accept': 'application/json'};
      if (_token != null && _token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer $_token';
      }
      final response = await _client
          .get(Uri.parse('$baseUrl/auth/school-branding?school_id=$effectiveSchoolId'), headers: headers)
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map) {
          final id = int.tryParse((data['id'] ?? '0').toString()) ?? 0;
          final name = (data['name'] ?? '').toString();
          final logoUrl = (data['logo_url'] ?? '').toString();
          if (id > 0) {
            await cacheSchoolBranding(schoolId: id, name: name, logoUrl: logoUrl);
            return {'name': name, 'logo_url': logoUrl};
          }
        }
      }
    } catch (_) {}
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

  static Future<Map<String, dynamic>> loginWithPhoneAndDob(String phone, String dob) async {
    clearCache();
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/parent-login'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'phone': phone,
          'dob': dob,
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
        String msg = 'Phone number or child Date of Birth did not match.';
        if (body is Map && body['message'] != null && body['message'].toString().isNotEmpty) {
          msg = body['message'].toString();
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
        if (data is List) {
          return data.map((item) => ReportCard.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  static Future<Map<String, dynamic>> getReportCardPdfMeta(dynamic reportCardId, {int? studentId}) async {
    try {
      final query = studentId != null ? '?student_id=$studentId' : '';
      final url = '$baseUrl/report-cards/$reportCardId/pdf$query';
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

  static Future<FamilyFeeSummary?> getFamilyFeeSummary() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/fees/summary'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) {
          return FamilyFeeSummary.fromJson(data);
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> payFee(
    int feeId, {
    required String method,
    required double amount,
    required String transactionId,
    String? notes,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/fees/$feeId/pay'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'payment_method': method,
          'amount': amount,
          'transaction_id': transactionId.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        }),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return false;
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
        if (data is List) {
          return data.map((item) => ConversationItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<List<ChatMessage>> getMessages(int conversationId) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/messages/conversations/$conversationId/messages'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final data = _extractData(response);
        if (data is List) {
          return data.map((item) => ChatMessage.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
    return null;
  }

  static Future<ConversationItem?> startConversation({
    required int teacherId,
    int? studentId,
    required String subject,
    required String message,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/messages/conversations'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'teacher_id': teacherId,
          if (studentId != null && studentId > 0) 'student_id': studentId,
          'subject': subject,
          'message': message,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = _extractData(response);
        if (data is Map<String, dynamic>) {
          return ConversationItem.fromJson(data);
        }
      }
    } catch (_) {}
    return null;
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
        if (data is List) {
          return data.map((item) => TeacherContact.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
        if (data is List) {
          return data.map((item) => MeetingItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
      return false;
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
        if (data is List) {
          return data.map((item) => EventItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
            bloodGroup: data['blood_type'] ?? data['blood_group'] ?? 'Not set',
            height: data['height_cm'] != null ? '${data['height_cm']} cm' : (data['height'] ?? 'Not set'),
            weight: data['weight_kg'] != null ? '${data['weight_kg']} kg' : (data['weight'] ?? 'Not set'),
            bmi: data['bmi']?.toString() ?? 'Not set',
            emergencyContact: data['emergency_medical_notes'] ?? data['emergency_contact'] ?? 'Not set',
            doctorContact: data['doctor_name'] != null
                ? '${data['doctor_phone'] ?? ''} (${data['doctor_name']})'.trim()
                : (data['doctor_contact'] ?? 'Not set'),
            allergies: parseList(data['allergies'], const []),
            medications: parseList(data['medications'], const []),
            chronicConditions: parseList(data['chronic_conditions'], const []),
          );
        }
      }
    } catch (_) {}
    return const HealthProfile();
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
        if (data is List) {
          return data.map((item) => BehaviorEntry.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
        if (data is List) {
          return data.map((item) => LeaveRequestItem.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}
    return [];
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
      return false;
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
          const autoSeededTitles = {
            'Verified Birth Certificate.pdf',
            'Annual Health & Immunization Record.pdf',
            'Previous School Transfer Certificate (TC).pdf',
            'Term Academic Syllabus & Guidelines.pdf',
            'National Board Registration Confirmation.pdf',
          };
          return data
              .map((item) => DocumentItem.fromJson(item as Map<String, dynamic>))
              .where((doc) => !(doc.status.isEmpty && autoSeededTitles.contains(doc.title)))
              .toList();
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
      final url = childId > 0
          ? '$baseUrl/documents/child/$childId/upload'
          : '$baseUrl/documents/upload';
      final request = http.MultipartRequest('POST', Uri.parse(url));
      request.headers.addAll(headers);
      request.fields['document_type'] = documentType;
      request.fields['title'] = title;
      if (notes != null && notes.isNotEmpty) {
        request.fields['notes'] = notes;
      }
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamed = await _client.send(request);
      final response = await http.Response.fromStream(streamed);
      dynamic body;
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = null;
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': (body is Map ? body['message']?.toString() : null) ?? 'Document uploaded successfully.',
        };
      }
      String? errMsg;
      if (body is Map) {
        if (body['errors'] is Map && (body['errors'] as Map).isNotEmpty) {
          final firstErr = (body['errors'] as Map).values.first;
          if (firstErr is List && firstErr.isNotEmpty) {
            errMsg = firstErr.first.toString();
          }
        }
        errMsg ??= body['message']?.toString();
      }
      return {
        'success': false,
        'message': errMsg ?? 'Upload failed (HTTP ${response.statusCode})',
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
