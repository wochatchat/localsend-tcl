import 'dart:convert';

import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/tv_input_diagnostic_log.dart';
import 'package:localsend_app/util/tv_input_protocol.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Sends a one-shot control message to a phone and asks it to open the existing
/// TV keyboard page connected to this TV's IME server.
Future<bool> requestPhoneKeyboard({
  required Ref ref,
  required Device phone,
  required String fieldName,
  required String initialText,
}) async {
  final tv = ref.read(deviceFullInfoProvider);
  final tvIp = tv.ip;
  final requestId = _uuid.v4();
  await writeTvInputDiagnosticLog(
    'tv_request_begin',
    fields: {
      'requestId': requestId,
      'tvIp': tvIp,
      'tvPort': tv.port,
      'phoneIp': phone.ip,
      'phonePort': phone.port,
      'phoneAlias': phone.alias,
      'tvFingerprint': _fingerprintPrefix(tv.fingerprint),
      'field': fieldName,
    },
  );
  if (tvIp == null || tvIp == '-' || phone.ip == null) {
    await writeTvInputDiagnosticLog('tv_request_rejected', fields: {'requestId': requestId, 'reason': 'missing_address'});
    return false;
  }

  final payload = encodeTvInputRequest(
    requestId: requestId,
    fieldName: fieldName,
    initialText: initialText,
    tvFingerprint: tv.fingerprint,
    tvPin: ref.read(settingsProvider).receivePin,
  );
  final bytes = utf8.encode(payload);
  if (bytes.length > 16 * 1024) {
    await writeTvInputDiagnosticLog('tv_request_rejected', fields: {'requestId': requestId, 'reason': 'payload_too_large', 'bytes': bytes.length});
    return false;
  }

  await writeTvInputDiagnosticLog('tv_prepare_send', fields: {'requestId': requestId, 'bytes': bytes.length, 'fileName': tvInputRequestFileName});
  try {
    await ref.notifier(sendProvider).startSession(
        target: phone,
        files: [
          CrossFile(
            name: tvInputRequestFileName,
            fileType: FileType.text,
            size: bytes.length,
            thumbnail: null,
            asset: null,
            path: null,
            bytes: bytes,
            lastModified: null,
            lastAccessed: null,
          ),
        ],
        background: true,
        diagnosticTag: 'tv-input:$requestId',
      );
    await writeTvInputDiagnosticLog('tv_send_session_returned', fields: {'requestId': requestId});
    return true;
  } catch (e) {
    await writeTvInputDiagnosticLog('tv_send_session_failed', fields: {'requestId': requestId, 'errorType': e.runtimeType});
    return false;
  }
}

String _fingerprintPrefix(String value) => value.length <= 12 ? value : value.substring(0, 12);
