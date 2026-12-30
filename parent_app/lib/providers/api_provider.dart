import 'package:flutter/material.dart';
import '../data/app_data.dart';
import '../services/api_service.dart';

class ApiProvider extends ChangeNotifier {
  static const Child _emptyChild = Child(
    id: 0,
    name: 'Student',
    grade: '',
    section: '',
    avatar: 'S',
    schoolName: '',
    gpa: 0.0,
    attendance: 0.0,
    colorHex: 0xFF7475F9,
    rank: 0,
  );

  bool _isLoading = false;
  Map<String, dynamic>? _userProfile;
  List<Child> _children = [];
  Child? _selectedChild;
  
  List<Assignment> _assignments = [];
  List<AttendanceRecord> _attendance = [];
  List<ExamItem> _exams = [];
  List<FeeRecord> _fees = [];
  List<SubjectGrade> _subjects = [];
  List<ReportCard> _reportCards = [];
  List<AppNotification> _notifications = [];
  List<TeacherContact> _teachers = [];
  List<MeetingItem> _meetings = [];
  List<EventItem> _events = [];
  List<LeaveRequestItem> _leaveRequests = [];
  List<BehaviorEntry> _behaviorRecords = [];
  List<DocumentItem> _documents = [];
  List<ConversationItem> _conversations = [];
  HealthProfile _healthProfile = const HealthProfile();
  BusInfo? _busInfo;
  FamilyFeeSummary? _familyFeeSummary;

  bool get isLoading => _isLoading;
  Map<String, dynamic>? get userProfile => _userProfile;
  List<Child> get children => _children;
  Child get selectedChild => _selectedChild ?? (_children.isNotEmpty ? _children.first : _emptyChild);
  
  List<Assignment> get assignments => _assignments;
  List<AttendanceRecord> get attendance => _attendance;
  List<ExamItem> get exams => _exams;
  List<FeeRecord> get fees => _fees;
  List<SubjectGrade> get subjects => _subjects;
  List<ReportCard> get reportCards => _reportCards;
  List<AppNotification> get notifications => _notifications;
  List<TeacherContact> get teachers => _teachers;
  List<MeetingItem> get meetings => _meetings;
  List<EventItem> get events => _events;
  List<LeaveRequestItem> get leaveRequests => _leaveRequests;
  List<BehaviorEntry> get behaviorRecords => _behaviorRecords;
  List<DocumentItem> get documents => _documents;
  List<ConversationItem> get conversations => _conversations;
  HealthProfile get healthProfile => _healthProfile;
  BusInfo? get busInfo => _busInfo;
  FamilyFeeSummary? get familyFeeSummary => _familyFeeSummary;

  int get unreadNotificationsCount => notifications.where((n) => !n.isRead).length;

  ApiProvider() {
    if (ApiService.token != null && ApiService.token!.isNotEmpty) {
      loadAllData();
    }
  }

  void selectChild(Child child) {
    _selectedChild = child;
    notifyListeners();
    loadChildSpecificData();
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        ApiService.getProfile(),
        ApiService.getChildren(),
        ApiService.getNotifications(),
        ApiService.getEvents(),
        ApiService.getTeachers(),
        ApiService.getConversations(),
      ]);

      _userProfile = results[0] as Map<String, dynamic>?;
      _children = results[1] as List<Child>;
      if (_children.isNotEmpty) {
        _selectedChild = _children.first;
        final schoolId = _selectedChild!.schoolId ?? int.tryParse((_userProfile?['school_id'] ?? '').toString());
        ApiService.cacheSchoolBranding(
          schoolId: schoolId,
          name: _selectedChild!.schoolName,
          logoUrl: _selectedChild!.schoolLogo,
        );
      }
      _notifications = results[2] as List<AppNotification>;
      _events = results[3] as List<EventItem>;
      _teachers = results[4] as List<TeacherContact>;
      _conversations = results[5] as List<ConversationItem>;

      await loadChildSpecificData();
    } catch (_) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadChildSpecificData() async {
    final childId = _selectedChild?.id;
    try {
      final results = await Future.wait([
        ApiService.getAssignments(childId: childId),
        ApiService.getAttendance(childId: childId),
        ApiService.getExams(childId: childId),
        ApiService.getFees(childId: childId),
        ApiService.getSubjects(childId: childId),
        ApiService.getReportCards(childId: childId),
        ApiService.getBusInfo(childId: childId),
        ApiService.getMeetings(childId: childId),
        ApiService.getLeaveRequests(childId: childId),
        ApiService.getBehaviorRecords(childId: childId),
        ApiService.getChildHealth(childId),
        ApiService.getDocuments(childId: childId),
        ApiService.getFamilyFeeSummary(),
      ]);

      _assignments = results[0] as List<Assignment>;
      _attendance = results[1] as List<AttendanceRecord>;
      _exams = results[2] as List<ExamItem>;
      _fees = results[3] as List<FeeRecord>;
      _subjects = results[4] as List<SubjectGrade>;
      _reportCards = results[5] as List<ReportCard>;
      _busInfo = results[6] as BusInfo?;
      _meetings = results[7] as List<MeetingItem>;
      _leaveRequests = results[8] as List<LeaveRequestItem>;
      _behaviorRecords = results[9] as List<BehaviorEntry>;
      _healthProfile = results[10] as HealthProfile;
      _documents = results[11] as List<DocumentItem>;
      _familyFeeSummary = results[12] as FamilyFeeSummary?;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshConversations() async {
    try {
      _conversations = await ApiService.getConversations();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshReportCards() async {
    try {
      final childId = _selectedChild?.id;
      final cards = await ApiService.getReportCards(childId: childId);
      _reportCards = cards;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshMeetings() async {
    try {
      final childId = _selectedChild?.id;
      final list = await ApiService.getMeetings(childId: childId);
      _meetings = list;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    _notifications = _notifications
        .map((n) => AppNotification(
              id: n.id,
              title: n.title,
              body: n.body,
              time: n.time,
              type: n.type,
              isRead: true,
              childName: n.childName,
            ))
        .toList();
    notifyListeners();
    await ApiService.markAllNotificationsRead();
  }

  Future<void> markNotificationRead(int? id) async {
    if (id == null) return;
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      final n = _notifications[idx];
      _notifications[idx] = AppNotification(
        id: n.id,
        title: n.title,
        body: n.body,
        time: n.time,
        type: n.type,
        isRead: true,
        childName: n.childName,
      );
      notifyListeners();
      await ApiService.markNotificationRead(id);
    }
  }

  Future<void> dismissNotification(int? id) async {
    if (id == null) return;
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
    await ApiService.dismissNotification(id);
  }
}
