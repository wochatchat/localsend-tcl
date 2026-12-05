import 'dart:convert';

import 'package:localsend_app/util/message_preview.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';

const _requestPrefix = '\u0000LOCAL_SEND_TV_KEYBOARD_REQUEST:';

Map<String, dynamic>? _decodeRequest(String? preview) {
  if (preview == null || !preview.startsWith(_requestPrefix)) return null;
  try {
    final value = jsonDecode(preview.substring(_requestPrefix.length));
    return value is Map ? value.cast<String, dynamic>() : null;
  } catch (_) {
    return null;
  }
}

String encodeTvInputRequest({
  required String requestId,
  required String fieldName,
  required String initialText,
  required String tvFingerprint,
  required String? tvPin,
}) {
  return '$_requestPrefix${jsonEncode({
    'v': 1,
    'id': requestId,
    'field': fieldName,
    'text': initialText,
    'tv': tvFingerprint,
    if (tvPin != null && tvPin.isNotEmpty) 'pin': tvPin,
  })}';
}

Map<String, dynamic>? decodeTvInputRequest(Iterable<FileDto> files) {
  final value = _decodeRequest(extractMessagePreview(files));
  if (value?['v'] != 1 ||
      value?['id'] is! String ||
      value?['field'] is! String ||
      value?['text'] is! String ||
      value?['tv'] is! String ||
      (value?['pin'] != null && value?['pin'] is! String)) {
    return null;
  }
  return value;
}
