import 'package:flutter/material.dart';
import '../services/api_service.dart';

class StudentProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isSearching = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  List<dynamic> _students = [];
  Map<String, dynamic>? _selectedStudent;
  bool _isLoadingDetails = false;
  String? _detailsError;

  int _currentPage = 1;
  int _totalPages = 1;
  int _totalEnrolled = 0;
  int _totalFiltered = 0;
  bool _hasMore = false;
  int _requestSequence = 0;
  static const int perPage = 30;

  String _currentQuery = '';
  int? _selectedClassId;
  int? _selectedSectionId;

  List<dynamic> _classes = [];
  bool _isLoadingClasses = false;

  bool get isSearching => _isSearching;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingDetails => _isLoadingDetails;
  String? get detailsError => _detailsError;
  String? get errorMessage => _errorMessage;
  List<dynamic> get students => _students;
  Map<String, dynamic>? get selectedStudent => _selectedStudent;

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalEnrolled => _totalEnrolled;
  int get totalFiltered => _totalFiltered;
  bool get hasMore => _hasMore;
  List<dynamic> get classes => _classes;
  int? get selectedClassId => _selectedClassId;
  int? get selectedSectionId => _selectedSectionId;

  Future<void> fetchClasses() async {
    _isLoadingClasses = true;
    final res = await _api.getStudentClasses();
    _isLoadingClasses = false;
    if (res.success && res.data != null) {
      _classes = res.data!;
      notifyListeners();
    }
  }

  Future<void> search(
    String query, {
    int? classId,
    int? sectionId,
    int page = 1,
    bool reset = true,
  }) async {
    final targetPage = reset ? 1 : page.clamp(1, _totalPages > 0 ? _totalPages : 1);
    final seq = ++_requestSequence;

    _isSearching = true;
    _isLoadingMore = false;
    _errorMessage = null;
    _currentQuery = query;
    _selectedClassId = classId;
    _selectedSectionId = sectionId;
    if (reset) {
      _currentPage = 1;
      _students = [];
    }
    notifyListeners();

    final res = await _api.getStudentsDirectory(
      query: _currentQuery,
      classId: _selectedClassId,
      sectionId: _selectedSectionId,
      page: targetPage,
      perPage: perPage,
    );

    // Ignore stale responses if a newer search or page request was triggered
    if (seq != _requestSequence) return;

    _isSearching = false;
    _isLoadingMore = false;

    if (res.success && res.data != null) {
      final data = res.data!;
      final newStudents = (data['data'] as List<dynamic>?) ?? [];
      final pagination = (data['pagination'] as Map<String, dynamic>?) ?? {};

      _totalEnrolled = (data['total_enrolled'] as num?)?.toInt() ?? 0;
      _totalFiltered = (pagination['total'] as num?)?.toInt() ??
          (data['total'] as num?)?.toInt() ??
          newStudents.length;
      _totalPages = ((pagination['total_pages'] as num?)?.toInt() ?? 1).clamp(1, 999999);
      _currentPage = ((pagination['current_page'] as num?)?.toInt() ?? targetPage).clamp(1, _totalPages);
      _hasMore = (pagination['has_more'] as bool?) ?? (_currentPage < _totalPages);

      _students = newStudents;
      _errorMessage = null;
    } else {
      _errorMessage = res.message;
      if (reset) _students = [];
    }

    notifyListeners();
  }

  Future<void> goToPage(int page) async {
    if (_isSearching || page < 1 || page > _totalPages || page == _currentPage) return;
    await search(
      _currentQuery,
      classId: _selectedClassId,
      sectionId: _selectedSectionId,
      page: page,
      reset: false,
    );
  }

  Future<void> nextPage() => goToPage(_currentPage + 1);

  Future<void> previousPage() => goToPage(_currentPage - 1);

  Future<void> loadNextPage() => nextPage();

  Future<void> loadStudentDetails(int id) async {
    _isLoadingDetails = true;
    _detailsError = null;
    _selectedStudent = null;
    notifyListeners();

    final res = await _api.getStudentDetails(id);
    _isLoadingDetails = false;

    if (res.success && res.data != null) {
      _selectedStudent = res.data!;
    } else {
      _detailsError = res.message.isNotEmpty ? res.message : 'Unable to load student profile.';
    }
    notifyListeners();
  }

  Future<ApiResponse<dynamic>> createStudent({
    required String firstName,
    required String lastName,
    String? email,
    required String gender,
    String? phone,
    String? birthday,
    String? bloodType,
    String? address,
    required int classId,
    int? sectionId,
    String? rollNo,
    String? admissionNo,
    required String fatherName,
    required String fatherPhone,
    String? motherName,
    String? motherPhone,
    String? password,
    String? photo,
  }) async {
    final res = await _api.createStudent(
      firstName: firstName,
      lastName: lastName,
      email: email,
      gender: gender,
      phone: phone,
      birthday: birthday,
      bloodType: bloodType,
      address: address,
      classId: classId,
      sectionId: sectionId,
      rollNo: rollNo,
      admissionNo: admissionNo,
      fatherName: fatherName,
      fatherPhone: fatherPhone,
      motherName: motherName,
      motherPhone: motherPhone,
      password: password,
      photo: photo,
    );

    if (res.success) {
      // Refresh directory
      await search(_currentQuery, classId: _selectedClassId, sectionId: _selectedSectionId, reset: true);
    }

    return res;
  }

  Future<ApiResponse<dynamic>> updateStudentDetails(int id, Map<String, dynamic> data) async {
    final res = await _api.updateStudent(id, data);
    if (res.success) {
      await loadStudentDetails(id);
      await search(
        _currentQuery,
        classId: _selectedClassId,
        sectionId: _selectedSectionId,
        page: _currentPage,
        reset: false,
      );
    }
    return res;
  }
}
