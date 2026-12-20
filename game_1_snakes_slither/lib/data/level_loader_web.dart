import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('DecompressionStream')
extension type _DecompressionStream._(JSObject _) implements JSObject {
  external factory _DecompressionStream(String format);
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts);
  external JSObject stream();
}

@JS('Response')
extension type _Response._(JSObject _) implements JSObject {
  external factory _Response(JSObject body);
  external JSPromise<JSString> text();
}

extension type _ReadableStream(JSObject _) implements JSObject {
  external JSObject pipeThrough(_DecompressionStream transform);
}

Future<List<Map<String, dynamic>>> decodeAndMergeLevels({
  required Uint8List mainBytes,
  required Uint8List? altBytes,
  required Set<int> overrides,
  required List<Map<String, dynamic>> Function(
    List<Map<String, dynamic>> main,
    List<Map<String, dynamic>> alt,
    Set<int> overrides,
  ) applyOverrides,
}) async {
  final main = _parse(await _gunzip(mainBytes));
  final alt = altBytes == null ? const <Map<String, dynamic>>[] : _parse(await _gunzip(altBytes));
  return applyOverrides(main, alt, overrides);
}

Future<String> _gunzip(Uint8List bytes) async {
  final blob = _Blob([bytes.toJS].toJS);
  final stream = _ReadableStream(blob.stream());
  final decompressed = stream.pipeThrough(_DecompressionStream('gzip'));
  final text = await _Response(decompressed).text().toDart;
  return text.toDart;
}

List<Map<String, dynamic>> _parse(String json) =>
    ((jsonDecode(json) as Map<String, dynamic>)['levels'] as List).cast<Map<String, dynamic>>();
