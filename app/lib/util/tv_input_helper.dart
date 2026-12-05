import 'dart:convert';

import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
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
  if (tvIp == null || tvIp == '-' || phone.ip == null) return false;

  final payload = encodeTvInputRequest(
    requestId: _uuid.v4(),
    fieldName: fieldName,
    initialText: initialText,
    tvFingerprint: tv.fingerprint,
    tvPin: ref.read(settingsProvider).receivePin,
  );
  final bytes = utf8.encode(payload);
  if (bytes.length > 16 * 1024) return false;

  await ref.notifier(sendProvider).startSession(
        target: phone,
        files: [
          CrossFile(
            name: '.localsend-tv-keyboard-request',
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
      );
  return true;
}
