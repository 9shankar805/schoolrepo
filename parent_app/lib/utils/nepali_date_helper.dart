import 'package:nepali_utils/nepali_utils.dart';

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

  /// Converts an AD DateTime to formatted Nepali BS date, e.g. "2083 Mangsir 17 BS".
  static String formatDateTime(DateTime dt, {bool short = false}) {
    try {
      final bs = dt.toNepaliDateTime();
      final monthName = _bsMonths[(bs.month - 1).clamp(0, 11)];
      if (short) {
        final m = bs.month.toString().padLeft(2, '0');
        final d = bs.day.toString().padLeft(2, '0');
        return '${bs.year}-$m-$d BS';
      }
      return '${bs.year} $monthName ${bs.day} BS';
    } catch (_) {
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      return '${dt.year}-$m-$d';
    }
  }

  /// Returns today's date in Nepali BS, e.g. "2083 Mangsir 17 BS".
  static String today({bool short = false}) => formatDateTime(DateTime.now(), short: short);

  /// Parses an AD date string (e.g. "2026-12-03" or ISO-8601) and returns Nepali BS.
  /// If already BS (year 2070-2099), formats as BS directly.
  /// If non-date text (e.g. "Yesterday", ""), returns [raw] as-is.
  static String toBs(String? raw, {bool short = false}) {
    if (raw == null) return '';
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final match = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(trimmed);
    if (match != null) {
      final y = int.tryParse(match.group(1)!);
      final m = int.tryParse(match.group(2)!);
      final d = int.tryParse(match.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 32) {
        if (y >= 2070 && y <= 2099) {
          final monthName = _bsMonths[(m - 1).clamp(0, 11)];
          if (short) {
            return '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')} BS';
          }
          return '$y $monthName $d BS';
        }
        try {
          final ad = DateTime(y, m, d);
          return formatDateTime(ad, short: short);
        } catch (_) {}
      }
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      if (parsed.year >= 2070 && parsed.year <= 2099) {
        final monthName = _bsMonths[(parsed.month - 1).clamp(0, 11)];
        return short
            ? '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')} BS'
            : '${parsed.year} $monthName ${parsed.day} BS';
      }
      return formatDateTime(parsed, short: short);
    }

    return trimmed;
  }

  /// Formats a date range in BS, e.g. "2083 Mangsir 17 BS – 2083 Mangsir 19 BS".
  static String rangeToBs(String? start, String? end, {bool short = true}) {
    final s = toBs(start, short: short);
    final e = toBs(end, short: short);
    if (e.isEmpty || s == e) return s;
    return '$s – $e';
  }
}
