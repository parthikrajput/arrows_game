import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:isolate';
import 'dart:typed_data';

Future<List<Map<String, dynamic>>> decodeAndMergeLevels({
  required Uint8List mainBytes,
  required Uint8List? altBytes,
  required Set<int> overrides,
  required List<Map<String, dynamic>> Function(
    List<Map<String, dynamic>> main,
    List<Map<String, dynamic>> alt,
    Set<int> overrides,
  ) applyOverrides,
}) {
  return Isolate.run(() => applyOverrides(
        _parse(_gunzip(mainBytes)),
        altBytes == null ? const [] : _parse(_gunzip(altBytes)),
        overrides,
      ));
}

String _gunzip(Uint8List bytes) => utf8.decode(gzip.decode(bytes));

List<Map<String, dynamic>> _parse(String json) =>
    ((jsonDecode(json) as Map<String, dynamic>)['levels'] as List).cast<Map<String, dynamic>>();
