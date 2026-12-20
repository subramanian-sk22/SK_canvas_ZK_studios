import 'dart:convert';
import 'dart:io';

import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

Future<void> saveBytes(String name, Uint8List bytes) async {
  final mobile = Platform.isAndroid || Platform.isIOS;
  final path = await FilePicker.platform.saveFile(
    fileName: name,
    bytes: mobile ? bytes : null,
  );
  if (path != null && !mobile) {
    await File(path).writeAsBytes(bytes, flush: true);
  }
}

class Connection {
  final _client = HttpClient();
  Cookie? _cookie;
  void close() => _client.close(force: true);
  Future<String> send(Uri url, String data) async {
    final req = await _client.postUrl(url);
    req.followRedirects = false;
    req.headers.set('Origin', url.origin);
    req.headers.set('Content-Type', 'application/json');
    if (_cookie != null) req.cookies.add(_cookie!);
    req.add(utf8.encode(data));
    final res = await req.close();
    for (final c in res.cookies) {
      if (c.name == 'sk_canvas_zk_studios_local' ||
          c.name == '__Host-sk_canvas_zk_studios')
        _cookie = c.value.isEmpty ? null : c;
    }
    return utf8.decoder.bind(res).join();
  }
}
