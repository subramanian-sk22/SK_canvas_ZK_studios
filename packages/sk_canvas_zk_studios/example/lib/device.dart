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
