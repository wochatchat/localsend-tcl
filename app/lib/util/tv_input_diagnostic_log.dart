import 'package:flutter/foundation.dart';
import 'package:localsend_app/util/native/channel/android_channel.dart' as android_channel;
import 'package:localsend_app/util/native/platform_check.dart';

/// Writes a single redacted TV input diagnostic event to the Android log file.
///
/// Keep values passed here limited to connection metadata. Values whose keys
/// look like secrets or user text are redacted before crossing the channel.
Future<String?> writeTvInputDiagnosticLog(
  String event, {
  Map<String, Object?> fields = const {},
}) async {
  if (!checkPlatform([TargetPlatform.android])) return null;
  final parts = <String>['TV_INPUT', 'event=${_safe(event)}'];
  for (final entry in fields.entries) {
    final key = _safe(entry.key);
    final value = _isSensitiveKey(entry.key) ? '<redacted>' : _safe(entry.value);
    parts.add('$key=$value');
  }
  return android_channel.appendTvInputDiagnosticLog(parts.join(' '));
}

Future<String?> tvInputDiagnosticLogPathAndroid() {
  if (!checkPlatform([TargetPlatform.android])) return Future.value(null);
  return android_channel.tvInputDiagnosticLogPathAndroid();
}

bool _isSensitiveKey(String key) => RegExp(r'(pin|password|secret|token|body|content|initial.?text|value)', caseSensitive: false).hasMatch(key);

String _safe(Object? value) => value?.toString().replaceAll(RegExp(r'[\r\n]'), ' ').replaceAll('=', ':') ?? 'null';
