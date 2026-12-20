import 'package:http/http.dart' as http;

import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<void> saveBytes(String name, Uint8List bytes) async {
  final blob = web.Blob(
      [bytes.toJS].toJS, web.BlobPropertyBag(type: 'application/octet-stream'));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..style.display = "none";
  try {
    web.document.body!.appendChild(link);
    link.click();
  } finally {
    link.remove();
    // Allow the browser to read the Blob before releasing it.
    Future<void>.delayed(
        const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  }
}

class Connection {
  final _client = http.Client();
  void close() => _client.close();
  Future<String> send(Uri url, String data) async {
    if (url.origin != Uri.base.origin)
      throw StateError('Use the Flutter build served by the team server.');
    final response = await _client.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: data,
    );
    return response.body;
  }
}
