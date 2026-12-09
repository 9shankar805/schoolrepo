import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Resolves relative or malformed backend media URLs to a valid network URL.
String? resolveMediaUrl(dynamic rawPrimary, [dynamic rawFallback]) {
  String? raw;
  for (final candidate in [rawPrimary, rawFallback]) {
    final str = candidate?.toString().trim();
    if (str != null && str.isNotEmpty && str.toLowerCase() != 'null') {
      raw = str;
      break;
    }
  }
  if (raw == null) return null;

  final base = ApiService().baseUrl.replaceAll(RegExp(r'/api(/.*)?$'), '');

  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    var fixed = raw.replaceAll('/storage/storage/', '/storage/');
    final uri = Uri.tryParse(fixed);
    if (uri != null &&
        (uri.host == 'localhost' ||
            uri.host == '127.0.0.1' ||
            uri.host == '10.0.2.2')) {
      final baseUri = Uri.tryParse(base);
      if (baseUri != null) {
        fixed = uri
            .replace(
              scheme: baseUri.scheme,
              host: baseUri.host,
              port: baseUri.hasPort ? baseUri.port : null,
            )
            .toString();
      }
    }
    return Uri.encodeFull(fixed);
  }

  final clean = raw
      .replaceFirst(RegExp(r'^/?storage/'), '')
      .replaceFirst(RegExp(r'^/'), '');
  return Uri.encodeFull('$base/storage/$clean');
}

/// Circular user avatar backed by CachedNetworkImage with graceful initial fallback.
class UserAvatar extends StatelessWidget {
  final dynamic photoUrl;
  final dynamic fallbackPhoto;
  final String name;
  final double radius;
  final double? fontSize;
  final Color color;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.fallbackPhoto,
    this.radius = 20,
    this.fontSize,
    this.color = AppTheme.royalBlue,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = resolveMediaUrl(photoUrl, fallbackPhoto);
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?';
    final size = radius * 2;
    final effectiveFontSize = fontSize ?? (radius * 0.75);

    Widget fallback() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: color,
              fontSize: effectiveFontSize,
            ),
          ),
        );

    if (resolved == null) return fallback();

    final memSize = (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(64, 320);

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: resolved,
        width: size,
        height: size,
        memCacheWidth: memSize,
        memCacheHeight: memSize,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      ),
    );
  }
}
