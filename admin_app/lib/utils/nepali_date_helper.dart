import 'package:nepali_utils/nepali_utils.dart';

/// Shared Bikram Sambat (BS) date conversion and formatting helpers.
class NepaliDateHelper {
  static const List<String> _bsMonths = [
    'Baisakh',
    'Jestha',
    'Ashadh',
    'Shrawan',
    'Bhadra',
    'Ashwin',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
  ];

  static DateTime? _parseAd(dynamic input) {
    if (input == null) return null;
    if (input is DateTime) return input;
    final raw = input.toString().trim();
    if (raw.isEmpty || raw.toLowerCase() == 'null' || raw == 'N/A' || raw == '-') {
      return null;
    }
    return DateTime.tryParse(raw) ?? DateTime.tryParse(raw.split(' ').first);
  }

  /// Returns e.g. "2083-08-20 BS" from an AD DateTime or ISO string.
  static String toBsShort(dynamic adDate, {String fallback = 'N/A'}) {
    final dt = _parseAd(adDate);
    if (dt == null) return fallback;
    try {
      final bs = dt.toNepaliDateTime();
      final y = bs.year.toString().padLeft(4, '0');
      final m = bs.month.toString().padLeft(2, '0');
      final d = bs.day.toString().padLeft(2, '0');
      return '$y-$m-$d BS';
    } catch (_) {
      return adDate.toString().split('T').first;
    }
  }

  /// Returns e.g. "Mangsir 20, 2083 BS" from an AD DateTime or ISO string.
  static String toBsLong(dynamic adDate, {String fallback = 'N/A'}) {
    final dt = _parseAd(adDate);
    if (dt == null) return fallback;
    try {
      final bs = dt.toNepaliDateTime();
      final monthName = _bsMonths[(bs.month - 1).clamp(0, 11)];
      return '$monthName ${bs.day}, ${bs.year} BS';
    } catch (_) {
      return toBsShort(adDate, fallback: fallback);
    }
  }

  /// Returns e.g. "2071-01-01 BS (2014-04-14 AD)" for DOB & official records.
  static String formatBsWithAd(dynamic adDate, {String fallback = 'N/A'}) {
    final dt = _parseAd(adDate);
    if (dt == null) return fallback;
    final bsStr = toBsShort(dt);
    final adStr = '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    return '$bsStr ($adStr AD)';
  }

  /// Today's date in BS, e.g. "Mangsir 20, 2083 BS".
  static String todayBsLong() => toBsLong(DateTime.now());

  /// Today's date in BS short format, e.g. "2083-08-20 BS".
  static String todayBsShort() => toBsShort(DateTime.now());
}
