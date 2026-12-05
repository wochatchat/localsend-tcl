import 'dart:convert';

import 'package:localsend_app/util/message_preview.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';

const tvInputRequestFileName = '.localsend-tv-keyboard-request.txt';
const _legacyTvInputRequestFileName = '.localsend-tv-keyboard-request';
const _requestPrefix = '\u0000LOCAL_SEND_TV_KEYBOARD_REQUEST:';

bool isTvInputRequestFileName(String fileName) {
  return fileName == tvInputRequestFileName || fileName == _legacyTvInputRequestFileName;
}

bool _isTvInputRequestFile(FileDto file) {
  // Older builds used the extensionless name. Keep accepting it because the
  // request body is still authenticated by the sender certificate/fingerprint
  // in ReceiveController.
  return isTvInputRequestFileName(file.fileName);
}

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
  final requestFiles = files.where(_isTvInputRequestFile).toList(growable: false);
  if (requestFiles.length != 1 || files.length != 1) return null;
  final file = requestFiles.single;
  final preview = file.preview;
  if (preview == null || file.size > maxMessagePreviewBytes || !isMessagePreviewWithinLimit(preview)) return null;
  final value = _decodeRequest(preview);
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
