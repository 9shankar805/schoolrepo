import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'discipline_pastoral_screen.dart';
import 'certificate_manager_screen.dart';
import 'campus_infirmary_screen.dart';
import 'student_id_card_screen.dart';
import '../providers/student_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/glass_container.dart';
import '../widgets/user_avatar.dart';

class StudentSearchScreen extends StatefulWidget {
  const StudentSearchScreen({Key? key}) : super(key: key);

  @override
  State<StudentSearchScreen> createState() => _StudentSearchScreenState();
}

class _StudentSearchScreenState extends State<StudentSearchScreen> {
  final _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ApiService _api = ApiService();
  int? _activeClassId;
  Timer? _searchDebounce;

  String? _resolveStudentPhoto(dynamic s) {
    if (s == null || s is! Map) return null;
    final candidates = [s['photo_url'], s['photo']];
    String? raw;
    for (final c in candidates) {
      final str = c?.toString().trim();
      if (str != null && str.isNotEmpty && str.toLowerCase() != 'null') {
        raw = str;
        break;
      }
    }
    if (raw == null) return null;

    final base = _api.baseUrl.replaceAll(RegExp(r'/api(/.*)?$'), '');

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      var fixed = raw.replaceAll('/storage/storage/', '/storage/');
      final uri = Uri.tryParse(fixed);
      if (uri != null &&
          (uri.host == 'localhost' || uri.host == '127.0.0.1' || uri.host == '10.0.2.2')) {
        final baseUri = Uri.tryParse(base);
        if (baseUri != null) {
          fixed = uri.replace(
            scheme: baseUri.scheme,
            host: baseUri.host,
            port: baseUri.hasPort ? baseUri.port : null,
          ).toString();
        }
      }
      return Uri.encodeFull(fixed);
    }

    final clean = raw.replaceFirst(RegExp(r'^/?storage/'), '').replaceFirst(RegExp(r'^/'), '');
    return Uri.encodeFull('$base/storage/$clean');
  }

  Widget _buildStudentAvatar(dynamic s, {double radius = 20, double fontSize = 16}) {
    final photoUrl = _resolveStudentPhoto(s);
    final nameStr = (s is Map ? (s['first_name'] ?? s['name'] ?? 'S') : 'S').toString().trim();
    final initial = nameStr.isNotEmpty ? nameStr[0].toUpperCase() : 'S';
    final size = radius * 2;

    Widget fallback() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.royalBlue.withValues(alpha: 0.1),
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.royalBlue,
              fontSize: fontSize,
            ),
          ),
        );

    if (photoUrl == null) return fallback();

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: photoUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      ),
    );
  }

  void _showFullPhotoDialog(BuildContext context, dynamic s) {
    final photoUrl = _resolveStudentPhoto(s);
    if (photoUrl == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.black,
                constraints: const BoxConstraints(maxHeight: 480),
                child: CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator(color: Colors.white)),
                  ),
                  errorWidget: (_, __, ___) => const SizedBox(
                    height: 220,
                    child: Center(child: Icon(Icons.broken_image, color: Colors.white54, size: 48)),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, color: Colors.white, size: 18),
              ),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _cropImagePath(String sourcePath) async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: sourcePath,
        maxWidth: 800,
        maxHeight: 800,
        compressQuality: 85,
        compressFormat: ImageCompressFormat.jpg,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop & Rotate Photo',
            toolbarColor: AppTheme.royalBlue,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppTheme.royalBlue,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.original,
            ],
          ),
          IOSUiSettings(
            title: 'Crop & Rotate Photo',
            aspectRatioLockEnabled: false,
            resetAspectRatioEnabled: true,
            rotateButtonsHidden: false,
            rotateClockwiseButtonHidden: false,
            aspectRatioPickerButtonHidden: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.original,
            ],
          ),
        ],
      );

      if (cropped == null) return null;
      final bytes = await cropped.readAsBytes();
      return {
        'bytes': bytes,
        'base64': 'data:image/jpeg;base64,${base64Encode(bytes)}',
      };
    } on MissingPluginException {
      final rawBytes = await File(sourcePath).readAsBytes();
      return _openDartRotateFallback(rawBytes);
    }
  }

  Future<Map<String, dynamic>?> _openDartRotateFallback(Uint8List sourceBytes) async {
    if (!mounted) return null;
    int quarterTurns = 0;
    bool saving = false;

    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Rotate Photo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: RotatedBox(
                    quarterTurns: quarterTurns,
                    child: Image.memory(sourceBytes, fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.rotate_left_rounded, size: 18),
                    label: const Text('Left'),
                    onPressed: saving ? null : () => setS(() => quarterTurns = (quarterTurns + 3) % 4),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.rotate_right_rounded, size: 18),
                    label: const Text('Right'),
                    onPressed: saving ? null : () => setS(() => quarterTurns = (quarterTurns + 1) % 4),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              icon: saving
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_rounded, size: 16),
              label: const Text('Save Photo'),
              onPressed: saving
                  ? null
                  : () async {
                      setS(() => saving = true);
                      final codec = await ui.instantiateImageCodec(sourceBytes);
                      final frame = await codec.getNextFrame();
                      final src = frame.image;
                      final swap = quarterTurns % 2 == 1;
                      final outW = (swap ? src.height : src.width).toDouble();
                      final outH = (swap ? src.width : src.height).toDouble();
                      final recorder = ui.PictureRecorder();
                      final canvas = ui.Canvas(recorder);
                      canvas.translate(outW / 2, outH / 2);
                      canvas.rotate(quarterTurns * math.pi / 2);
                      canvas.drawImage(src, ui.Offset(-src.width / 2, -src.height / 2), ui.Paint());
                      final pic = recorder.endRecording();
                      final outImg = await pic.toImage(outW.round(), outH.round());
                      final byteData = await outImg.toByteData(format: ui.ImageByteFormat.png);
                      src.dispose();
                      codec.dispose();
                      outImg.dispose();
                      final outBytes = byteData?.buffer.asUint8List() ?? sourceBytes;
                      if (ctx.mounted) {
                        Navigator.pop(ctx, {
                          'bytes': outBytes,
                          'base64': 'data:image/png;base64,${base64Encode(outBytes)}',
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _cropExistingUrlDirect(String existingPhotoUrl) async {
    try {
      final res = await http.get(Uri.parse(existingPhotoUrl)).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
        throw Exception('Could not download current photo (${res.statusCode})');
      }
      // Decode any format (including WebP) and write a clean PNG for native cropper compatibility
      final codec = await ui.instantiateImageCodec(res.bodyBytes);
      final frame = await codec.getNextFrame();
      final pngData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      final outBytes = pngData?.buffer.asUint8List() ?? res.bodyBytes;
      final tempFile = File('${Directory.systemTemp.path}/student_crop_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(outBytes);
      return await _cropImagePath(tempFile.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open crop & rotate: $e'), backgroundColor: AppTheme.crimson),
        );
      }
      return null;
    }
  }

  Future<Map<String, dynamic>?> _pickPhotoFromSource(BuildContext ctx, {String? existingPhotoUrl}) async {
    final choice = await showModalBottomSheet<String>(
      context: ctx,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Student Photo',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (existingPhotoUrl != null && existingPhotoUrl.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.crop_rotate_rounded, color: AppTheme.purple),
                  title: const Text('Crop & Rotate Current Photo'),
                  onTap: () => Navigator.pop(sheetCtx, 'crop_existing'),
                ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.royalBlue),
                title: const Text('Take Photo with Camera'),
                onTap: () => Navigator.pop(sheetCtx, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppTheme.emerald),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(sheetCtx, 'gallery'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return null;
    try {
      if (choice == 'crop_existing' && existingPhotoUrl != null) {
        return await _cropExistingUrlDirect(existingPhotoUrl);
      }

      final source = choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 92,
      );
      if (picked == null) return null;
      return await _cropImagePath(picked.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to edit photo: $e'), backgroundColor: AppTheme.crimson),
        );
      }
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final prov = Provider.of<StudentProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      prov.fetchClasses();
      prov.search('');
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(StudentProvider prov, int page) async {
    await prov.goToPage(page);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  void _onClassFilterSelected(int? classId) {
    setState(() => _activeClassId = classId);
    Provider.of<StudentProvider>(context, listen: false).search(
      _searchController.text.trim(),
      classId: classId,
      reset: true,
    );
  }

  void _showAddStudentModal() {
    final firstCtrl = TextEditingController();
    final lastCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final rollCtrl = TextEditingController();
    final admCtrl = TextEditingController();
    final fatherCtrl = TextEditingController();
    final fatherPhoneCtrl = TextEditingController();
    final motherCtrl = TextEditingController();
    final motherPhoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController(text: 'Kathmandu, Nepal');
    final passwordCtrl = TextEditingController();
    String gender = 'Male';
    String bloodGroup = 'O+';
    String? birthday;
    Uint8List? pickedPhotoBytes;
    String? pickedPhotoBase64;
    int? selectedClassId = _activeClassId;
    int? selectedSectionId;

    final prov = Provider.of<StudentProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final selectedClassObj = prov.classes.firstWhere(
            (c) => c['id'] == selectedClassId,
            orElse: () => null,
          );
          final availableSections = (selectedClassObj?['sections'] as List<dynamic>?) ?? [];

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'New Student Admission',
                        style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Section 1: Student Information
                  Text('STUDENT INFORMATION', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.royalBlue, letterSpacing: 0.5)),
                  const SizedBox(height: 10),
                  Center(
                    child: GestureDetector(
                      onTap: () async {
                        final res = await _pickPhotoFromSource(ctx);
                        if (res != null) {
                          setModalState(() {
                            pickedPhotoBytes = res['bytes'] as Uint8List;
                            pickedPhotoBase64 = res['base64'] as String;
                          });
                        }
                      },
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: AppTheme.royalBlue.withValues(alpha: 0.1),
                                backgroundImage: pickedPhotoBytes != null ? MemoryImage(pickedPhotoBytes!) : null,
                                child: pickedPhotoBytes == null
                                    ? const Icon(Icons.person_rounded, size: 36, color: AppTheme.royalBlue)
                                    : null,
                              ),
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: AppTheme.royalBlue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            pickedPhotoBytes != null ? 'Tap to change photo' : 'Add Student Photo (Optional)',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: firstCtrl,
                          decoration: const InputDecoration(labelText: 'First Name *', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: lastCtrl,
                          decoration: const InputDecoration(labelText: 'Last Name *', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: gender,
                          decoration: const InputDecoration(labelText: 'Gender *', isDense: true),
                          items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                          onChanged: (val) => setModalState(() => gender = val ?? 'Male'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: bloodGroup,
                          decoration: const InputDecoration(labelText: 'Blood Group', isDense: true),
                          items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'].map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                          onChanged: (val) => setModalState(() => bloodGroup = val ?? 'O+'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Student Phone', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime(2014, 1, 1),
                              firstDate: DateTime(1995),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setModalState(() {
                                birthday = picked.toIso8601String().split('T').first;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Date of Birth',
                              isDense: true,
                              suffixIcon: Icon(Icons.calendar_today_rounded, size: 16),
                            ),
                            child: Text(
                              birthday != null ? NepaliDateHelper.toBsShort(birthday) : 'Select DOB (BS)',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: birthday != null ? AppTheme.dark : AppTheme.grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Student Email (Optional - Auto if blank)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section 2: Academic Enrollment
                  Text('ACADEMIC ENROLLMENT', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.royalBlue, letterSpacing: 0.5)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: (() {
                          final uniqueClasses = <int, Map<String, dynamic>>{};
                          for (final c in prov.classes) {
                            if (c is Map && c['id'] != null) {
                              uniqueClasses[c['id'] as int] = Map<String, dynamic>.from(c);
                            }
                          }
                          final items = uniqueClasses.values.map<DropdownMenuItem<int>>((c) {
                            return DropdownMenuItem<int>(
                              value: c['id'],
                              child: Text(c['class_name'] ?? 'Class'),
                            );
                          }).toList();
                          final safeValue = uniqueClasses.containsKey(selectedClassId)
                              ? selectedClassId
                              : null;

                          return DropdownButtonFormField<int>(
                            value: safeValue,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Class / Grade *', isDense: true),
                            hint: const Text('Select Class'),
                            items: items,
                            onChanged: (val) {
                              setModalState(() {
                                selectedClassId = val;
                                selectedSectionId = null;
                              });
                            },
                          );
                        })(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: (() {
                          final uniqueSections = <int, Map<String, dynamic>>{};
                          for (final s in availableSections) {
                            if (s is Map && s['id'] != null) {
                              uniqueSections[s['id'] as int] = Map<String, dynamic>.from(s);
                            }
                          }
                          final items = uniqueSections.values.map<DropdownMenuItem<int>>((s) {
                            return DropdownMenuItem<int>(
                              value: s['id'],
                              child: Text('Sec ${s['name']}'),
                            );
                          }).toList();
                          final safeValue = uniqueSections.containsKey(selectedSectionId)
                              ? selectedSectionId
                              : null;

                          return DropdownButtonFormField<int>(
                            value: safeValue,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Section', isDense: true),
                            hint: const Text('Section'),
                            items: items,
                            onChanged: (val) => setModalState(() => selectedSectionId = val),
                          );
                        })(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rollCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Roll Number', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: admCtrl,
                          decoration: const InputDecoration(labelText: 'Admission No (Auto if blank)', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section 3: Parent & Contact Details
                  Text('GUARDIAN & EMERGENCY CONTACTS', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.royalBlue, letterSpacing: 0.5)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: fatherCtrl,
                          decoration: const InputDecoration(labelText: 'Father / Guardian Name *', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: fatherPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Guardian Phone *', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: motherCtrl,
                          decoration: const InputDecoration(labelText: 'Mother Name', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: motherPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Mother Phone', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: addressCtrl,
                          decoration: const InputDecoration(labelText: 'Residential Address', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: passwordCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Portal Password (Optional)', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Confirm & Enroll Student', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        if (firstCtrl.text.trim().isEmpty || lastCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter student first and last name.')));
                          return;
                        }
                        if (selectedClassId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select an enrollment class.')));
                          return;
                        }
                        if (fatherCtrl.text.trim().isEmpty || fatherPhoneCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Father or guardian contact details are required.')));
                          return;
                        }

                        Navigator.pop(ctx);

                        final res = await prov.createStudent(
                          firstName: firstCtrl.text.trim(),
                          lastName: lastCtrl.text.trim(),
                          email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
                          gender: gender,
                          phone: phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : null,
                          birthday: birthday,
                          bloodType: bloodGroup,
                          classId: selectedClassId!,
                          sectionId: selectedSectionId,
                          rollNo: rollCtrl.text.trim().isNotEmpty ? rollCtrl.text.trim() : null,
                          admissionNo: admCtrl.text.trim().isNotEmpty ? admCtrl.text.trim() : null,
                          fatherName: fatherCtrl.text.trim(),
                          fatherPhone: fatherPhoneCtrl.text.trim(),
                          motherName: motherCtrl.text.trim().isNotEmpty ? motherCtrl.text.trim() : null,
                          motherPhone: motherPhoneCtrl.text.trim().isNotEmpty ? motherPhoneCtrl.text.trim() : null,
                          address: addressCtrl.text.trim().isNotEmpty ? addressCtrl.text.trim() : null,
                          password: passwordCtrl.text.trim().isNotEmpty ? passwordCtrl.text.trim() : null,
                          photo: pickedPhotoBase64,
                        );

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                          ),
                        );
                      },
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

  void _showStudentProfile(BuildContext context, int studentId) {
    final studentProv = Provider.of<StudentProvider>(context, listen: false);
    studentProv.loadStudentDetails(studentId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer<StudentProvider>(
        builder: (context, prov, _) {
          if (prov.isLoadingDetails) {
            return const SizedBox(
              height: 320,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (prov.detailsError != null || prov.selectedStudent == null) {
            return SizedBox(
              height: 320,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 46, color: AppTheme.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      prov.detailsError ?? 'Unable to load student details.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () => prov.loadStudentDetails(studentId),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          final s = prov.selectedStudent!;
          final finance = s['finance'] ?? {};
          final attendance = s['attendance'] ?? {};
          final guardians = s['guardians'] ?? {};
          final transport = s['transport'] as Map<String, dynamic>?;
          final hostel = s['hostel'] as Map<String, dynamic>?;
          final library = s['library'] as Map<String, dynamic>?;
          final siblings = (s['siblings'] as List<dynamic>?) ?? [];
          final marks = (s['marks'] as List<dynamic>?) ?? [];
          final invoices = (s['invoices'] as List<dynamic>?) ?? [];
          final phone = guardians['father_phone'] ?? guardians['guardian_phone'] ?? s['phone'];
          final totalDues = (finance['total_dues'] ?? 0).toDouble();
          final medicalAlert = s['medical_alert'];
          final disciplinary = (s['disciplinary_records'] as List<dynamic>?) ?? [];

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollController) => SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header with Digital ID badge button
                  Row(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          GestureDetector(
                            onTap: () => _showFullPhotoDialog(context, s),
                            child: _buildStudentAvatar(s, radius: 34, fontSize: 22),
                          ),
                          GestureDetector(
                            onTap: () async {
                              final existingUrl = resolveMediaUrl(s['photo_url'], s['photo']);
                              final picked = (existingUrl != null && existingUrl.isNotEmpty)
                                  ? await _cropExistingUrlDirect(existingUrl)
                                  : await _pickPhotoFromSource(ctx);
                              if (picked != null && context.mounted) {
                                final res = await prov.updateStudentDetails(
                                  s['id'] as int,
                                  {'photo': picked['base64']},
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.success ? 'Student photo updated!' : res.message),
                                      backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                    ),
                                  );
                                }
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppTheme.royalBlue,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(Icons.crop_rotate_rounded, size: 13, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s['name'] ?? 'Student',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${s['class_section']} • Roll #${s['roll_no']}',
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                            ),
                            Text(
                              'Adm: ${s['admission_no']} • Blood: ${s['blood_type'] ?? "O+"}',
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                            ),
                            if (medicalAlert != null && medicalAlert.toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.roseLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppTheme.crimson.withOpacity(0.4)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.emergency_rounded, size: 12, color: AppTheme.crimson),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'CRITICAL: ${medicalAlert.toString().toUpperCase()}',
                                        style: const TextStyle(
                                          color: AppTheme.crimson,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.3,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Digital ID Card & Edit Details Action Buttons
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.royalBlue,
                            side: const BorderSide(color: AppTheme.royalBlue),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          icon: const Icon(Icons.badge_outlined, size: 17),
                          label: const Text('Digital ID Badge', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          onPressed: () => _showIdCardDialog(context, s),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.royalBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          onPressed: () => _showEditStudentModal(context, s),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Speed Contacts (Call / WhatsApp)
                  if (phone != null && phone.toString().isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                            icon: const Icon(Icons.phone, size: 16),
                            label: const Text('Call Guardian', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.emerald),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final cleanPhone = phone.toString().replaceAll(RegExp(r'\D'), '');
                              launchUrl(Uri.parse('https://wa.me/$cleanPhone'));
                            },
                            icon: const Icon(Icons.chat, size: 16),
                            label: const Text('WhatsApp', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Attendance & Fee Health Cards
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Attendance Rate', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                              const SizedBox(height: 4),
                              Text(
                                '${attendance['rate'] ?? 100}%',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.royalBlue,
                                ),
                              ),
                              Text(
                                '${attendance['present_days'] ?? 0}/${attendance['total_days'] ?? 0} days present',
                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: totalDues > 0 ? AppTheme.roseLight : AppTheme.emeraldLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Financial Dues', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                              const SizedBox(height: 4),
                              Text(
                                totalDues > 0 ? 'NPR ${totalDues.toInt()}' : 'Cleared (NPR 0)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: totalDues > 0 ? AppTheme.crimson : AppTheme.emerald,
                                ),
                              ),
                              Text(
                                totalDues > 0 ? '${finance['unpaid_bills'] ?? 1} unpaid invoice' : 'All fees paid',
                                style: TextStyle(fontSize: 10, color: totalDues > 0 ? AppTheme.crimson : AppTheme.emerald),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Collect Fee Shortcut
                  if (totalDues > 0) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.emerald),
                        icon: const Icon(Icons.payments_outlined, size: 16),
                        label: Text('Collect Fee (NPR ${totalDues.toInt()}) Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        onPressed: () => _showCollectFeeModal(context, s),
                      ),
                    ),
                  ],

                  // Medical Alert Banner (if any)
                  if (medicalAlert != null && medicalAlert.toString().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.roseLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.crimson.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.medical_services_outlined, color: AppTheme.crimson, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('MEDICAL ALERT / ALLERGIES', style: TextStyle(color: AppTheme.crimson, fontSize: 10, fontWeight: FontWeight.bold)),
                                Text(medicalAlert.toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Personal & Enrollment Info
                  const SizedBox(height: 20),
                  _buildSectionTitle('PERSONAL & ENROLLMENT DETAILS'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      children: [
                        _buildInfoKeyValue('Gender / Blood', '${s['gender'] ?? 'N/A'} • ${s['blood_type'] ?? 'O+'}'),
                        const Divider(height: 14),
                        _buildInfoKeyValue('Date of Birth', NepaliDateHelper.formatBsWithAd(s['birthday'])),
                        const Divider(height: 14),
                        _buildInfoKeyValue('Student Phone', (s['phone']?.toString().isNotEmpty == true) ? s['phone'].toString() : 'N/A'),
                        const Divider(height: 14),
                        _buildInfoKeyValue('Email', (s['email']?.toString().isNotEmpty == true) ? s['email'].toString() : 'N/A'),
                        const Divider(height: 14),
                        _buildInfoKeyValue('Address', (s['address']?.toString().isNotEmpty == true) ? s['address'].toString() : 'N/A'),
                      ],
                    ),
                  ),

                  // Siblings in School
                  const SizedBox(height: 20),
                  _buildSectionTitle('SIBLINGS IN SCHOOL (${siblings.length})'),
                  const SizedBox(height: 10),
                  if (siblings.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.family_restroom_rounded, size: 18, color: AppTheme.textMuted),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No siblings registered under the same guardian contact.',
                              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...siblings.map((sib) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                          leading: _buildStudentAvatar(sib, radius: 18, fontSize: 13),
                          title: Text(
                            sib['name'] ?? 'Sibling',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          subtitle: Text(
                            '${sib['class_section'] ?? 'Class'} • Roll #${sib['roll_no'] ?? '-'}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                          trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: AppTheme.royalBlue),
                          onTap: () {
                            Navigator.pop(ctx);
                            _showStudentProfile(context, sib['id'] as int);
                          },
                        ),
                      );
                    }),

                  // Campus Facilities & Lifecycle Section
                  const SizedBox(height: 20),
                  _buildSectionTitle('CAMPUS FACILITIES & LIFECYCLE (BUS / HOSTEL / LIBRARY)'),
                  const SizedBox(height: 10),

                  // Transport / Bus Card
                  if (transport != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppTheme.amberLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.directions_bus, color: Color(0xFFD97706), size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Bus: ${transport['route_name'] ?? 'Bus Route'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: AppTheme.emeraldLight, borderRadius: BorderRadius.circular(8)),
                                      child: const Text('ACTIVE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('Stop: ${transport['stop_name']} • ${transport['direction']}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.access_time, size: 12, color: AppTheme.textMuted),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Pickup: ${transport['morning_pickup']} | Drop: ${transport['afternoon_dropoff']}',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (transport['assignment_id'] != null)
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppTheme.crimson,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        icon: const Icon(Icons.link_off_rounded, size: 14),
                                        label: const Text('Remove Bus', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                        onPressed: () async {
                                          final res = await _api.removeTransportPassenger(transport['assignment_id'] as int);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(res.message),
                                                backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                              ),
                                            );
                                            if (res.success) prov.loadStudentDetails(studentId);
                                          }
                                        },
                                      ),
                                    const SizedBox(width: 6),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.royalBlue,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: const Icon(Icons.swap_horiz_rounded, size: 14),
                                      label: const Text('Change Route', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      onPressed: () => _showAssignBusModal(context, s),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _buildUnassignedFacilityCard(
                      icon: Icons.directions_bus_outlined,
                      color: const Color(0xFFD97706),
                      bg: AppTheme.amberLight,
                      title: 'School Bus / Transport',
                      subtitle: 'No bus route assigned',
                      assignLabel: 'Assign Bus',
                      onAssign: () => _showAssignBusModal(context, s),
                    ),

                  // Hostel Card
                  if (hostel != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.bed, color: AppTheme.royalBlue, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Hostel: ${hostel['hostel_name'] ?? 'Hostel Boarding'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(8)),
                                      child: Text(hostel['room_type'] ?? 'Standard', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.royalBlue)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('Room #${hostel['room_number']} • Bed: ${hostel['bed_name']}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                if (hostel['allocation_id'] != null) ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.crimson,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: const Icon(Icons.logout_rounded, size: 14),
                                      label: const Text('Vacate Bed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      onPressed: () async {
                                        final res = await _api.vacateHostelBed(hostel['allocation_id'] as int);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(res.message),
                                              backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                            ),
                                          );
                                          if (res.success) prov.loadStudentDetails(studentId);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _buildUnassignedFacilityCard(
                      icon: Icons.bed_outlined,
                      color: AppTheme.royalBlue,
                      bg: AppTheme.primaryLight,
                      title: 'Hostel & Boarding',
                      subtitle: 'Day scholar (No hostel room assigned)',
                      assignLabel: 'Assign Bed',
                      onAssign: () => _showAssignHostelModal(context, s),
                    ),

                  // Library Card
                  if (library != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: AppTheme.emeraldLight, borderRadius: BorderRadius.circular(10)),
                                child: const Icon(Icons.menu_book, color: AppTheme.emerald, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Library Card: ${library['card_number']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: library['status'] == 'active' ? AppTheme.emeraldLight : AppTheme.roseLight,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            (library['status'] ?? 'active').toString().toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: library['status'] == 'active' ? AppTheme.emerald : AppTheme.crimson,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text('${library['active_loans_count'] ?? 0} active loans • Max: ${library['max_books'] ?? 3} books', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (library['id'] != null && library['status'] == 'active')
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.crimson,
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(Icons.block_rounded, size: 14),
                                  label: const Text('Suspend', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  onPressed: () async {
                                    final res = await _api.revokeLibraryMembership(library['id'] as int);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(res.message),
                                          backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                        ),
                                      );
                                      if (res.success) prov.loadStudentDetails(studentId);
                                    }
                                  },
                                ),
                              const SizedBox(width: 6),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.emerald,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 14),
                                label: const Text('Manage Card', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                onPressed: () => _showAssignLibraryModal(context, s, existing: library),
                              ),
                            ],
                          ),
                          if (((library['active_loans'] as List<dynamic>?) ?? []).isNotEmpty) ...[
                            const Divider(height: 16),
                            ...((library['active_loans'] as List<dynamic>)).map((book) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• ${book['title']}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    'Due: ${book['due_date']}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: book['status'] == 'overdue' ? AppTheme.crimson : AppTheme.textMuted,
                                      fontWeight: book['status'] == 'overdue' ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                          ],
                        ],
                      ),
                    ),

                  if (library == null)
                    _buildUnassignedFacilityCard(
                      icon: Icons.menu_book_outlined,
                      color: AppTheme.emerald,
                      bg: AppTheme.emeraldLight,
                      title: 'Library Membership',
                      subtitle: 'No library card issued',
                      assignLabel: 'Issue Card',
                      onAssign: () => _showAssignLibraryModal(context, s),
                    ),

                  // Recent Academic Marks Section
                  if (marks.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSectionTitle('TERMINAL EXAMINATION MARKS'),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        children: marks.map<Widget>((m) {
                          final grade = m['grade']?.toString() ?? 'N/A';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m['course_name'] ?? 'Subject',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        m['exam_name'] ?? 'Exam',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${m['score']} pts',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _getGradeColor(grade).withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        grade,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: _getGradeColor(grade),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],

                  // Invoices & Billing Breakdown
                  if (invoices.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSectionTitle('RECENT FEE STATEMENTS'),
                    const SizedBox(height: 10),
                    ...invoices.map((inv) {
                      final isPaid = inv['status'] == 'paid';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(inv['title'] ?? 'Fee Statement', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                  Text('${inv['invoice_number']} • Due: ${inv['due_date'] ?? "N/A"}', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('NPR ${inv['total_amount']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isPaid ? AppTheme.emeraldLight : AppTheme.roseLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    inv['status'].toString().toUpperCase(),
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isPaid ? AppTheme.emerald : AppTheme.crimson),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  // Disciplinary Records (if any)
                  if (disciplinary.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSectionTitle('DISCIPLINARY INCIDENTS'),
                    const SizedBox(height: 10),
                    ...disciplinary.map((d) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.crimson.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(d['title'] ?? 'Incident', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.crimson)),
                              Text(d['date'] ?? '', style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(d['description'] ?? '', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                        ],
                      ),
                    )),
                  ],

                  // Guardian details
                  const SizedBox(height: 20),
                  _buildSectionTitle('GUARDIAN & EMERGENCY CONTACTS'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppTheme.borderLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        _buildContactRow('Father', guardians['father_name'] ?? 'N/A', guardians['father_phone']),
                        const Divider(height: 16),
                        _buildContactRow('Mother', guardians['mother_name'] ?? 'N/A', guardians['mother_phone']),
                        if (guardians['guardian_name'] != null && guardians['guardian_name'].toString().isNotEmpty) ...[
                          const Divider(height: 16),
                          _buildContactRow('Guardian', guardians['guardian_name'].toString(), guardians['guardian_phone']),
                        ],
                        const Divider(height: 16),
                        _buildContactRow('Address', s['address'] ?? 'N/A', null),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.shield_outlined, color: AppTheme.amber, size: 18),
                      label: const Text('Pastoral Care, Incidents & Merits', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dark)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppTheme.amber.withOpacity(0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DisciplinePastoralScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.verified_user_rounded, color: AppTheme.secondary, size: 18),
                      label: const Text('Issue Transfer, Character or Bonafide Certificate', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dark)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppTheme.secondary.withOpacity(0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CertificateManagerScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.local_hospital_rounded, color: AppTheme.rose, size: 18),
                      label: const Text('Campus Infirmary & Medical Health Profile', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dark)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppTheme.rose.withOpacity(0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CampusInfirmaryScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoKeyValue(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textMain),
          ),
        ),
      ],
    );
  }

  Widget _buildUnassignedFacilityCard({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    String assignLabel = 'Assign',
    VoidCallback? onAssign,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bg.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
              ],
            ),
          ),
          if (onAssign != null)
            ElevatedButton(
              onPressed: onAssign,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                assignLabel,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'NOT ASSIGNED',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
              ),
            ),
        ],
      ),
    );
  }

  void _showAssignBusModal(BuildContext context, Map<String, dynamic> s) {
    final studentId = s['id'] as int;
    final prov = Provider.of<StudentProvider>(context, listen: false);
    final feeCtrl = TextEditingController();
    int? selectedRouteId;
    int? selectedStopId;
    String direction = 'both';
    List<dynamic> routes = [];
    bool loading = true;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          if (loading && routes.isEmpty) {
            _api.getTransportRoutes().then((res) {
              if (ctx.mounted) {
                setModalState(() {
                  loading = false;
                  if (res.success && res.data != null) {
                    routes = res.data!;
                    if (routes.isNotEmpty) {
                      selectedRouteId = routes.first['id'] as int?;
                      feeCtrl.text = (routes.first['monthly_fee'] ?? 1500).toString();
                      final stops = (routes.first['stops'] as List<dynamic>?) ?? [];
                      if (stops.isNotEmpty) selectedStopId = stops.first['id'] as int?;
                    }
                  }
                });
              }
            });
          }

          final selectedRoute = routes.cast<Map<String, dynamic>?>().firstWhere(
                (r) => r?['id'] == selectedRouteId,
                orElse: () => null,
              );
          final stops = (selectedRoute?['stops'] as List<dynamic>?) ?? [];

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: loading
                ? const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()))
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Assign School Bus • ${s['name']}', style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 14),
                        if (routes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text('No active bus routes found. Please create a route in Transport Hub first.'),
                          )
                        else ...[
                          DropdownButtonFormField<int>(
                            value: selectedRouteId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Bus Route *', isDense: true),
                            items: routes.map<DropdownMenuItem<int>>((r) {
                              return DropdownMenuItem<int>(
                                value: r['id'] as int,
                                child: Text('${r['name']} (${r['vehicle_name'] ?? 'Bus'})'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setModalState(() {
                                selectedRouteId = val;
                                final rt = routes.firstWhere((r) => r['id'] == val, orElse: () => null);
                                if (rt != null) {
                                  feeCtrl.text = (rt['monthly_fee'] ?? 1500).toString();
                                  final st = (rt['stops'] as List<dynamic>?) ?? [];
                                  selectedStopId = st.isNotEmpty ? st.first['id'] as int? : null;
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          if (stops.isNotEmpty)
                            DropdownButtonFormField<int>(
                              value: stops.any((st) => st['id'] == selectedStopId) ? selectedStopId : null,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Bus Stop', isDense: true),
                              items: stops.map<DropdownMenuItem<int>>((st) {
                                return DropdownMenuItem<int>(
                                  value: st['id'] as int,
                                  child: Text('${st['name']} (${st['morning_pickup'] ?? ''})'),
                                );
                              }).toList(),
                              onChanged: (val) => setModalState(() => selectedStopId = val),
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: direction,
                                  decoration: const InputDecoration(labelText: 'Trip Direction', isDense: true),
                                  items: const [
                                    DropdownMenuItem(value: 'both', child: Text('Both (Pickup & Drop)')),
                                    DropdownMenuItem(value: 'pickup', child: Text('Morning Pickup Only')),
                                    DropdownMenuItem(value: 'drop', child: Text('Afternoon Drop Only')),
                                  ],
                                  onChanged: (val) => setModalState(() => direction = val ?? 'both'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: feeCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Monthly Fee (NPR)', isDense: true),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706), foregroundColor: Colors.white),
                              icon: const Icon(Icons.directions_bus_rounded),
                              label: Text(submitting ? 'Assigning...' : 'Assign Bus Route', style: const TextStyle(fontWeight: FontWeight.bold)),
                              onPressed: submitting || selectedRouteId == null
                                  ? null
                                  : () async {
                                      setModalState(() => submitting = true);
                                      final res = await _api.assignTransportPassenger(
                                        studentId: studentId,
                                        routeId: selectedRouteId!,
                                        stopId: selectedStopId,
                                        direction: direction,
                                        monthlyFee: double.tryParse(feeCtrl.text.trim()),
                                      );
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(res.message),
                                            backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                          ),
                                        );
                                        if (res.success) prov.loadStudentDetails(studentId);
                                      }
                                    },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  void _showAssignHostelModal(BuildContext context, Map<String, dynamic> s) {
    final studentId = s['id'] as int;
    final prov = Provider.of<StudentProvider>(context, listen: false);
    List<dynamic> slots = [];
    Map<String, dynamic>? selectedSlot;
    bool loading = true;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          if (loading && slots.isEmpty) {
            _api.getHostelAvailableSlots().then((res) {
              if (ctx.mounted) {
                setModalState(() {
                  loading = false;
                  if (res.success && res.data != null) {
                    final flattened = <Map<String, dynamic>>[];
                    for (final item in res.data!) {
                      if (item is! Map) continue;
                      final roomId = (item['room_id'] as num?)?.toInt();
                      final roomNumber = item['room_number']?.toString() ?? 'Room';
                      final beds = item['beds'];
                      if (beds is List) {
                        for (final b in beds) {
                          if (b is! Map) continue;
                          final bedId = (b['bed_id'] as num?)?.toInt();
                          if (roomId != null && bedId != null) {
                            flattened.add({
                              'room_id': roomId,
                              'room_number': roomNumber,
                              'bed_id': bedId,
                              'bed_name': b['bed_name']?.toString() ?? 'Bed',
                            });
                          }
                        }
                      } else if (item['bed_id'] != null && roomId != null) {
                        flattened.add(Map<String, dynamic>.from(item));
                      }
                    }
                    slots = flattened;
                    if (slots.isNotEmpty) {
                      selectedSlot = Map<String, dynamic>.from(slots.first as Map);
                    }
                  }
                });
              }
            });
          }

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: loading
                ? const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Assign Hostel Bed • ${s['name']}', style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      if (slots.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text('No vacant hostel beds available. Please add rooms/beds in Hostel Hub.'),
                        )
                      else ...[
                        DropdownButtonFormField<int>(
                          value: (selectedSlot?['bed_id'] as num?)?.toInt(),
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Available Room & Bed *', isDense: true),
                          items: slots.map<DropdownMenuItem<int>>((slot) {
                            final bedId = (slot['bed_id'] as num?)?.toInt() ?? 0;
                            final label = 'Room ${slot['room_number'] ?? ''} • ${slot['bed_name'] ?? 'Bed'}';
                            return DropdownMenuItem<int>(
                              value: bedId,
                              child: Text(label, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (val) {
                            final match = slots.firstWhere(
                              (sl) => (sl['bed_id'] as num?)?.toInt() == val,
                              orElse: () => null,
                            );
                            if (match != null) {
                              setModalState(() => selectedSlot = Map<String, dynamic>.from(match as Map));
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue, foregroundColor: Colors.white),
                            icon: const Icon(Icons.bed_rounded),
                            label: Text(submitting ? 'Allocating...' : 'Allocate Hostel Bed', style: const TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: submitting || selectedSlot == null
                                ? null
                                : () async {
                                    final roomId = (selectedSlot!['room_id'] as num?)?.toInt();
                                    final bedId = (selectedSlot!['bed_id'] as num?)?.toInt();
                                    if (roomId == null || bedId == null) return;
                                    setModalState(() => submitting = true);
                                    final res = await _api.allocateHostelBed(
                                      studentId: studentId,
                                      hostelRoomId: roomId,
                                      hostelBedId: bedId,
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(res.message),
                                          backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                                        ),
                                      );
                                      if (res.success) prov.loadStudentDetails(studentId);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }

  void _showAssignLibraryModal(BuildContext context, Map<String, dynamic> s, {Map<String, dynamic>? existing}) {
    final studentId = s['id'] as int;
    final prov = Provider.of<StudentProvider>(context, listen: false);
    final cardCtrl = TextEditingController(text: existing?['card_number']?.toString() ?? '');
    final maxBooksCtrl = TextEditingController(text: (existing?['max_books'] ?? 3).toString());
    final loanDaysCtrl = TextEditingController(text: (existing?['loan_days'] ?? 14).toString());
    String status = ['active', 'suspended', 'expired'].contains(existing?['status'])
        ? existing!['status'].toString()
        : 'active';
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${existing != null ? 'Manage' : 'Issue'} Library Card • ${s['name']}',
                style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: cardCtrl,
                decoration: const InputDecoration(
                  labelText: 'Library Card Number (Auto if blank)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: maxBooksCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max Books', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: loanDaysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Loan Days', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: 'Membership Status', isDense: true),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                  DropdownMenuItem(value: 'expired', child: Text('Expired')),
                ],
                onChanged: (val) => setModalState(() => status = val ?? 'active'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.emerald, foregroundColor: Colors.white),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(
                    submitting ? 'Saving...' : (existing != null ? 'Update Library Card' : 'Issue Library Card'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: submitting
                      ? null
                      : () async {
                          setModalState(() => submitting = true);
                          final res = await _api.assignLibraryMembership(
                            userId: studentId,
                            cardNumber: cardCtrl.text.trim(),
                            maxBooks: int.tryParse(maxBooksCtrl.text.trim()) ?? 3,
                            loanDays: int.tryParse(loanDaysCtrl.text.trim()) ?? 14,
                            status: status,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                              ),
                            );
                            if (res.success) prov.loadStudentDetails(studentId);
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditStudentModal(BuildContext context, Map<String, dynamic> s) {
    final guardians = (s['guardians'] as Map<String, dynamic>?) ?? {};
    final firstCtrl = TextEditingController(text: s['first_name']?.toString() ?? '');
    final lastCtrl = TextEditingController(text: s['last_name']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: s['phone']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: s['email']?.toString() ?? '');
    final rollCtrl = TextEditingController(text: s['roll_no']?.toString() == '-' ? '' : (s['roll_no']?.toString() ?? ''));
    final addressCtrl = TextEditingController(text: s['address']?.toString() ?? '');
    final fatherCtrl = TextEditingController(text: guardians['father_name']?.toString() ?? '');
    final fatherPhoneCtrl = TextEditingController(text: guardians['father_phone']?.toString() ?? '');
    final motherCtrl = TextEditingController(text: guardians['mother_name']?.toString() ?? '');
    final motherPhoneCtrl = TextEditingController(text: guardians['mother_phone']?.toString() ?? '');

    String gender = ['Male', 'Female', 'Other'].contains(s['gender']) ? s['gender'] as String : 'Male';
    final bloodChoices = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
    String bloodGroup = bloodChoices.contains(s['blood_type']) ? s['blood_type'] as String : 'O+';
    String? birthday = s['birthday']?.toString().split('T').first;
    Uint8List? pickedPhotoBytes;
    String? pickedPhotoBase64;
    final prov = Provider.of<StudentProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Student Details',
                      style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final existingUrl = resolveMediaUrl(s['photo_url'], s['photo']);
                      final res = await _pickPhotoFromSource(ctx, existingPhotoUrl: existingUrl);
                      if (res != null) {
                        setModalState(() {
                          pickedPhotoBytes = res['bytes'] as Uint8List;
                          pickedPhotoBase64 = res['base64'] as String;
                        });
                      }
                    },
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            if (pickedPhotoBytes != null)
                              CircleAvatar(
                                radius: 34,
                                backgroundImage: MemoryImage(pickedPhotoBytes!),
                              )
                            else
                              _buildStudentAvatar(s, radius: 34, fontSize: 22),
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: AppTheme.royalBlue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt_rounded, size: 13, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap to update student photo',
                          style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: firstCtrl,
                        decoration: const InputDecoration(labelText: 'First Name *', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: lastCtrl,
                        decoration: const InputDecoration(labelText: 'Last Name *', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: gender,
                        decoration: const InputDecoration(labelText: 'Gender', isDense: true),
                        items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                        onChanged: (val) => setModalState(() => gender = val ?? 'Male'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: bloodGroup,
                        decoration: const InputDecoration(labelText: 'Blood Group', isDense: true),
                        items: bloodChoices.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                        onChanged: (val) => setModalState(() => bloodGroup = val ?? 'O+'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Student Phone', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: DateTime.tryParse(birthday ?? '') ?? DateTime(2014, 1, 1),
                            firstDate: DateTime(1995),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setModalState(() => birthday = picked.toIso8601String().split('T').first);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date of Birth',
                            isDense: true,
                            suffixIcon: Icon(Icons.calendar_today_rounded, size: 16),
                          ),
                          child: Text(
                            birthday?.isNotEmpty == true ? NepaliDateHelper.toBsShort(birthday) : 'Select DOB (BS)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: birthday?.isNotEmpty == true ? AppTheme.dark : AppTheme.grey),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: rollCtrl,
                        decoration: const InputDecoration(labelText: 'Roll No', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(labelText: 'Residential Address', isDense: true),
                ),
                const SizedBox(height: 14),
                Text('GUARDIAN CONTACTS', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.royalBlue, letterSpacing: 0.5)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fatherCtrl,
                        decoration: const InputDecoration(labelText: 'Father Name', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: fatherPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Father Phone', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: motherCtrl,
                        decoration: const InputDecoration(labelText: 'Mother Name', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: motherPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Mother Phone', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      if (firstCtrl.text.trim().isEmpty || lastCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('First and last name cannot be empty.')),
                        );
                        return;
                      }
                      Navigator.pop(ctx);
                      final payload = <String, dynamic>{
                        'first_name': firstCtrl.text.trim(),
                        'last_name': lastCtrl.text.trim(),
                        'gender': gender,
                        'blood_type': bloodGroup,
                        'phone': phoneCtrl.text.trim(),
                        'roll_no': rollCtrl.text.trim(),
                        'address': addressCtrl.text.trim(),
                        'father_name': fatherCtrl.text.trim(),
                        'father_phone': fatherPhoneCtrl.text.trim(),
                        'mother_name': motherCtrl.text.trim(),
                        'mother_phone': motherPhoneCtrl.text.trim(),
                        if (emailCtrl.text.trim().isNotEmpty) 'email': emailCtrl.text.trim(),
                        if (birthday != null && birthday!.isNotEmpty) 'birthday': birthday,
                        if (pickedPhotoBase64 != null) 'photo': pickedPhotoBase64,
                      };
                      final res = await prov.updateStudentDetails(s['id'] as int, payload);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            backgroundColor: res.success ? AppTheme.emerald : AppTheme.crimson,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showIdCardDialog(BuildContext context, Map<String, dynamic> s) {
    final idCardNumber = s['id_card_number'] ?? 'ID-${1000 + (s['id'] as int? ?? 0)}';
    final bloodGroup = s['blood_type'] ?? 'O+';
    final rollNo = s['roll_no'] ?? '-';
    final admNo = s['admission_no'] ?? '-';
    final classSection = s['class_section'] ?? 'Class';
    final studentName = s['name'] ?? 'Student';
    final guardians = s['guardians'] ?? {};
    final phone = guardians['father_phone'] ?? guardians['guardian_phone'] ?? s['phone'] ?? 'N/A';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: GlassContainer(
          borderRadius: BorderRadius.circular(24),
          color: Colors.white.withOpacity(0.90),
          blur: 25.0,
          border: Border.all(color: Colors.white.withOpacity(0.95), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header School Ribbon
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.school, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'NEPAL SCHOOL HUB',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'OFFICIAL STUDENT IDENTITY CARD',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),

              // Student Photo & Core Identity
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Column(
                  children: [
                    // Photo avatar with gold frame
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Builder(
                          builder: (_) {
                            final photoUrl = _resolveStudentPhoto(s);
                            return Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFD97706), width: 3),
                                color: AppTheme.primaryLight,
                              ),
                              child: photoUrl != null
                                  ? ClipOval(
                                      child: CachedNetworkImage(
                                        imageUrl: photoUrl,
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => Center(
                                          child: Text(
                                            (s['first_name'] ?? 'S')[0],
                                            style: const TextStyle(
                                              fontSize: 34,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.royalBlue,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Text(
                                        (s['first_name'] ?? 'S')[0],
                                        style: const TextStyle(
                                          fontSize: 34,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.royalBlue,
                                        ),
                                      ),
                                    ),
                            );
                          },
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.emerald,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      studentName,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.royalBlue.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'ID: $idCardNumber',
                        style: const TextStyle(
                          color: AppTheme.royalBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Grid of Credentials
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _buildIdCell('CLASS / GRADE', classSection),
                              _buildIdCell('ROLL NUMBER', rollNo),
                            ],
                          ),
                          const Divider(height: 12),
                          Row(
                            children: [
                              _buildIdCell('ADMISSION NO', admNo),
                              _buildIdCell('BLOOD GROUP', bloodGroup, isBlood: true),
                            ],
                          ),
                          const Divider(height: 12),
                          Row(
                            children: [
                              _buildIdCell('GUARDIAN PHONE', phone.toString()),
                              _buildIdCell('VALIDITY', '2026 - 2027'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Barcode graphic
                    Column(
                      children: [
                        Container(
                          height: 30,
                          width: 200,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(32, (index) {
                              final isThick = index % 3 == 0;
                              return Container(
                                width: isThick ? 3.5 : 1.5,
                                color: Colors.black,
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '*$idCardNumber*',
                          style: GoogleFonts.sourceCodePro(
                            fontSize: 10,
                            letterSpacing: 2,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Actions
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentIdCardScreen(initialStudentId: s['id'] as int?),
                            ),
                          );
                        },
                        icon: const Icon(Icons.badge_rounded, size: 16),
                        label: const Text('Open Card Studio'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCollectFeeModal(BuildContext context, Map<String, dynamic> s) {
    final finance = s['finance'] ?? {};
    final totalDues = (finance['total_dues'] ?? 0).toDouble();
    final amountCtrl = TextEditingController(text: totalDues > 0 ? totalDues.toInt().toString() : '1000');
    final notesCtrl = TextEditingController(text: 'Counter payment for ${s['name']}');
    String selectedMethod = 'Cash';
    int? selectedInvoiceId;

    final invoices = (s['invoices'] as List<dynamic>?) ?? [];
    final unpaidInvoices = invoices.where((i) => i['status'] != 'paid').toList();
    if (unpaidInvoices.isNotEmpty) {
      selectedInvoiceId = unpaidInvoices.first['id'] as int?;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Collect Student Fee',
                      style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Student: ${s['name']} (${s['class_section']})',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),

                // Amount
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Collection Amount (NPR) *',
                    prefixText: 'NPR ',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),

                // Payment Method
                const Text('Payment Channel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Cash', 'eSewa', 'Khalti', 'Bank Transfer', 'Cheque'].map((method) {
                    final isSel = selectedMethod == method;
                    return ChoiceChip(
                      label: Text(method, style: TextStyle(fontSize: 12, color: isSel ? Colors.white : Colors.black87)),
                      selected: isSel,
                      selectedColor: AppTheme.royalBlue,
                      onSelected: (val) {
                        if (val) setSheetState(() => selectedMethod = method);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Invoice selection if any
                if (unpaidInvoices.isNotEmpty) ...[
                  (() {
                    final uniqueInvs = <int, Map<String, dynamic>>{};
                    for (final inv in unpaidInvoices) {
                      if (inv is Map && inv['id'] != null) {
                        uniqueInvs[inv['id'] as int] = Map<String, dynamic>.from(inv);
                      }
                    }
                    final items = uniqueInvs.values.map<DropdownMenuItem<int>>((inv) {
                      return DropdownMenuItem<int>(
                        value: inv['id'] as int,
                        child: Text('${inv['invoice_number']} - ${inv['title']} (Due: NPR ${inv['due_amount']})'),
                      );
                    }).toList();
                    final safeVal = uniqueInvs.containsKey(selectedInvoiceId) ? selectedInvoiceId : (uniqueInvs.isNotEmpty ? uniqueInvs.keys.first : null);

                    return DropdownButtonFormField<int>(
                      value: safeVal,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Apply to Bill / Invoice', isDense: true),
                      items: items,
                      onChanged: (val) => setSheetState(() => selectedInvoiceId = val),
                    );
                  })(),
                  const SizedBox(height: 14),
                ],

                // Notes
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Receipt Notes / Remarks',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 20),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.emerald),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Record Counter Payment & Print', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      final parsedAmount = double.tryParse(amountCtrl.text.trim());
                      if (parsedAmount == null || parsedAmount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a valid payment amount.')),
                        );
                        return;
                      }

                      Navigator.pop(ctx);

                      final res = await _api.collectFee(
                        studentId: s['id'] as int,
                        amount: parsedAmount,
                        paymentMethod: selectedMethod,
                        invoiceId: selectedInvoiceId,
                        notes: notesCtrl.text.trim(),
                      );

                      if (res.success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message.isNotEmpty ? res.message : 'NPR $parsedAmount collected successfully!'),
                            backgroundColor: AppTheme.emerald,
                          ),
                        );
                        // Reload student profile
                        Provider.of<StudentProvider>(context, listen: false).loadStudentDetails(s['id'] as int);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res.message), backgroundColor: AppTheme.crimson),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: AppTheme.royalBlue,
        letterSpacing: 0.6,
      ),
    );
  }

  Color _getGradeColor(String grade) {
    if (grade.startsWith('A')) return AppTheme.emerald;
    if (grade.startsWith('B')) return AppTheme.royalBlue;
    if (grade.startsWith('C')) return const Color(0xFFD97706);
    if (grade.startsWith('D')) return Colors.orange;
    return AppTheme.crimson;
  }

  Widget _buildIdCell(String label, String value, {bool isBlood = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppTheme.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 2),
          Row(
            children: [
              if (isBlood) const Icon(Icons.water_drop, size: 12, color: AppTheme.crimson),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isBlood ? AppTheme.crimson : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(String label, String value, String? phone) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
        if (phone != null && phone.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.phone, size: 16, color: AppTheme.royalBlue),
            onPressed: () => launchUrl(Uri.parse('tel:$phone')),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<StudentProvider>(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: (isDark ? AppTheme.darkCard : Colors.white).withOpacity(0.92),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Student 360° Directory',
              style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${prov.totalEnrolled} Enrolled • ${prov.totalFiltered} Matching',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Enroll New Student',
            onPressed: _showAddStudentModal,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              prov.fetchClasses();
              prov.search(_searchController.text.trim(), classId: _activeClassId, reset: true);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppTheme.royalBlue,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Add Student', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: _showAddStudentModal,
      ),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: (isDark ? AppTheme.darkCard : Colors.white).withOpacity(0.94),
              border: Border(
                bottom: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7), width: 1.0),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E5EA).withOpacity(0.65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {});
                          _searchDebounce?.cancel();
                          _searchDebounce = Timer(const Duration(milliseconds: 400), () {
                            prov.search(val.trim(), classId: _activeClassId, reset: true);
                          });
                        },
                        onSubmitted: (val) {
                          _searchDebounce?.cancel();
                          prov.search(val.trim(), classId: _activeClassId, reset: true);
                        },
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Search student name, roll, phone, admission...',
                          hintStyle: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                          prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF8E8E93)),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.cancel, size: 16, color: Color(0xFF8E8E93)),
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    _searchController.clear();
                                    setState(() {});
                                    prov.search('', classId: _activeClassId, reset: true);
                                  },
                                )
                              : null,
                          filled: false,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Class Filter Pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildClassPill(null, 'All (${prov.totalEnrolled})'),
                          const SizedBox(width: 8),
                          ...prov.classes.map((c) {
                            final id = c['id'] as int;
                            final name = c['class_name'] ?? 'Class';
                            final count = c['student_count'] ?? 0;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildClassPill(id, '$name ($count)'),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

          // Results list with Page-by-Page Pagination
          Expanded(
            child: prov.isSearching
                ? const Center(child: CircularProgressIndicator())
                : prov.students.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                prov.errorMessage != null ? Icons.cloud_off_rounded : Icons.people_outline,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                prov.errorMessage ?? 'No student records found.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              if (prov.errorMessage != null) ...[
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () => prov.search(
                                    _searchController.text.trim(),
                                    classId: _activeClassId,
                                    reset: true,
                                  ),
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('Retry'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => prov.search(
                          _searchController.text.trim(),
                          classId: _activeClassId,
                          page: prov.currentPage,
                          reset: false,
                        ),
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: prov.students.length + 1,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
                          itemBuilder: (ctx, idx) {
                            if (idx >= prov.students.length) {
                              return _buildPaginationBar(prov);
                            }

                            final s = prov.students[idx];
                            final phone = s['guardian_phone'];

                            return GlassContainer(
                              margin: const EdgeInsets.only(bottom: 8),
                              borderRadius: BorderRadius.circular(16),
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                                onTap: () => _showStudentProfile(context, s['id']),
                                leading: _buildStudentAvatar(s, radius: 20, fontSize: 16),
                                title: Text(
                                  s['name'] ?? '',
                                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14, color: AppTheme.textMain),
                                ),
                                subtitle: Text(
                                  '${s['class_section']} • Roll ${s['roll_no']}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (phone != null && phone.toString().isNotEmpty && phone != 'N/A')
                                      IconButton(
                                        icon: const Icon(Icons.phone, color: AppTheme.emerald, size: 18),
                                        onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                                      ),
                                    const Icon(Icons.chevron_right, size: 18, color: Color(0xFFC7C7CC)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationBar(StudentProvider prov) {
    final total = prov.totalFiltered;
    final currentPage = prov.currentPage;
    final totalPages = prov.totalPages;
    final startItem = total == 0 ? 0 : ((currentPage - 1) * StudentProvider.perPage) + 1;
    final endItem = (startItem + prov.students.length - 1).clamp(0, total);

    // Build up to 5 visible page numbers centered around currentPage
    int startPage = (currentPage - 2).clamp(1, totalPages);
    int endPage = (startPage + 4).clamp(1, totalPages);
    if (endPage - startPage < 4) {
      startPage = (endPage - 4).clamp(1, totalPages);
    }
    final pages = [for (int p = startPage; p <= endPage; p++) p];

    return GlassContainer(
      margin: const EdgeInsets.only(top: 6),
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        children: [
          Text(
            'Showing $startItem–$endItem of $total students • Page $currentPage of $totalPages',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
          if (totalPages > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildPageActionBtn(
                  icon: Icons.chevron_left_rounded,
                  label: 'Prev',
                  enabled: currentPage > 1 && !prov.isSearching,
                  onTap: () => _goToPage(prov, currentPage - 1),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: pages.map((p) {
                        final isCurrent = p == currentPage;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: isCurrent || prov.isSearching ? null : () => _goToPage(prov, p),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: isCurrent ? AppTheme.royalBlue : const Color(0xFFE5E5EA).withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$p',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent ? Colors.white : AppTheme.textMain,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _buildPageActionBtn(
                  icon: Icons.chevron_right_rounded,
                  label: 'Next',
                  iconAfter: true,
                  enabled: currentPage < totalPages && !prov.isSearching,
                  onTap: () => _goToPage(prov, currentPage + 1),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPageActionBtn({
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback onTap,
    bool iconAfter = false,
  }) {
    final fg = enabled ? AppTheme.royalBlue : Colors.grey.shade400;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: enabled ? AppTheme.royalBlue.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!iconAfter) Icon(icon, size: 16, color: fg),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            if (iconAfter) Icon(icon, size: 16, color: fg),
          ],
        ),
      ),
    );
  }

  Widget _buildClassPill(int? classId, String label) {
    final isSelected = _activeClassId == classId;
    return GestureDetector(
      onTap: () => _onClassFilterSelected(classId),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.royalBlue : const Color(0xFFE5E5EA).withOpacity(0.7),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.royalBlue.withOpacity(0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF3A3A3C),
          ),
        ),
      ),
    );
  }
}
