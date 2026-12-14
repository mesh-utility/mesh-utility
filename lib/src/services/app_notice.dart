import 'package:mesh_utility/src/app_version.dart';

class AppNotice {
  const AppNotice({
    required this.minAlpha,
    required this.message,
    required this.url,
  });

  final int minAlpha;
  final String message;
  final String url;
}

/// Parses `{min_version, message, url}`.
///
/// [min_version] may be a number or a string such as `30`, `Alpha-30`, or
/// `1.0.0-alpha.30+34`. Missing or invalid payloads return null.
AppNotice? parseAppNotice(Object? json) {
  if (json is! Map) return null;
  final minAlpha = _noticeMinAlpha(json['min_version']);
  final message = json['message'];
  final url = json['url'];
  if (minAlpha == null || message is! String || url is! String) return null;
  return AppNotice(minAlpha: minAlpha, message: message, url: url);
}

/// True only when [currentVersionLabel] is an older alpha than [notice].
bool appNeedsUpdate(String currentVersionLabel, AppNotice? notice) {
  if (notice == null) return false;
  final current = parseAlphaNumber(currentVersionLabel);
  if (current == null) return false;
  return current < notice.minAlpha;
}

int? _noticeMinAlpha(Object? raw) {
  if (raw is num) {
    if (!raw.isFinite || raw < 0 || raw != raw.roundToDouble()) return null;
    return raw.toInt();
  }
  if (raw is! String) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final asInt = int.tryParse(trimmed);
  if (asInt != null) {
    if (asInt < 0) return null;
    return asInt;
  }
  final fromAlpha = parseAlphaNumber(trimmed);
  if (fromAlpha == null || fromAlpha < 0) return null;
  return fromAlpha;
}
