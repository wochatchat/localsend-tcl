import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/tv_input_protocol.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';

FileDto _requestFile({
  required String name,
  required String preview,
  FileType fileType = FileType.text,
}) {
  return FileDto(
    id: 'request',
    fileName: name,
    size: preview.codeUnits.length,
    fileType: fileType,
    hash: null,
    preview: preview,
    metadata: null,
  );
}

void main() {
  final payload = encodeTvInputRequest(
    requestId: 'request-1',
    fieldName: 'search',
    initialText: 'hello',
    tvFingerprint: 'tv-fingerprint',
    tvPin: '1234',
  );

  test('decodes the canonical control file', () {
    final request = decodeTvInputRequest([
      _requestFile(name: tvInputRequestFileName, preview: payload),
    ]);

    expect(request, isNotNull);
    expect(request!['id'], 'request-1');
    expect(request['field'], 'search');
    expect(request['text'], 'hello');
    expect(request['tv'], 'tv-fingerprint');
  });

  test('decodes the extensionless control file from older builds', () {
    final request = decodeTvInputRequest([
      _requestFile(
        name: '.localsend-tv-keyboard-request',
        preview: payload,
        fileType: FileType.other,
      ),
    ]);

    expect(request, isNotNull);
    expect(request!['id'], 'request-1');
  });

  test('does not treat an ordinary text file as a control request', () {
    final request = decodeTvInputRequest([
      _requestFile(name: 'notes.txt', preview: payload),
    ]);

    expect(request, isNull);
  });

  test('rejects a control request mixed with another file', () {
    final request = decodeTvInputRequest([
      _requestFile(name: tvInputRequestFileName, preview: payload),
      _requestFile(name: 'extra.txt', preview: 'extra'),
    ]);

    expect(request, isNull);
  });
}
