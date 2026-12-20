import 'dart:convert';
import 'dart:ui' as ui;

import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

import 'transport.dart';

Future<void> saveText(String name, String text) =>
    saveBytes(name, Uint8List.fromList(utf8.encode(text)));

Future<PlatformFile?> pickFile() async {
  final result = await FilePicker.platform.pickFiles(withData: true);
  if (result == null) return null;
  final f = result.files.single;
  if (f.bytes == null || f.size > 19000000)
    throw const FormatException('Choose a file under 19 MB.');
  return f;
}

Future<String> svgData(String source) async {
  if (RegExp(
    r'<(image|script|foreignObject)|https?://(?!www.w3.org/)|xlink:href',
    caseSensitive: false,
  ).hasMatch(source))
    throw const FormatException(
      'Choose a standalone SVG with no external references.',
    );
  final picture = await vg.loadPicture(SvgStringLoader(source), null);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final size = picture.size;
  if (size.isEmpty) throw const FormatException('Empty SVG.');
  final factor = 128 / size.longestSide;
  canvas.translate(
    (128 - size.width * factor) / 2,
    (128 - size.height * factor) / 2,
  );
  canvas.scale(factor);
  canvas.drawPicture(picture.picture);
  picture.picture.dispose();
  final art = recorder.endRecording();
  final img = await art.toImage(128, 128);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  art.dispose();
  return 'data:image/png;base64,${base64Encode(data!.buffer.asUint8List())}';
}

Future<SKCanvasMap> readAssets(PlatformFile f) async {
  final ext = f.extension?.toLowerCase(), bytes = f.bytes!;
  final out = <String, dynamic>{};
  void add(String name, String data, String kind) {
    out[skLayerId()] = {'name': name, 'kind': kind, 'data': data};
  }

  if (ext == 'svg') {
    add(f.name, await svgData(utf8.decode(bytes)), 'icon');
  } else if (ext == 'png') {
    add(f.name, 'data:image/png;base64,${base64Encode(bytes)}', 'icon');
  } else if (['ttf', 'otf', 'woff', 'woff2'].contains(ext)) {
    add(f.name, 'data:font/$ext;base64,${base64Encode(bytes)}', 'font');
  } else if (ext == 'json') {
    final set = jsonDecode(utf8.decode(bytes)) as SKCanvasMap;
    for (final e in (set['icons'] as SKCanvasMap).entries.take(100)) {
      final a = e.value;
      final w = a['width'] ?? set['width'] ?? 24,
          h = a['height'] ?? set['height'] ?? 24;
      add(
        e.key,
        await svgData(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $w $h">${a["body"]}</svg>',
        ),
        'icon',
      );
    }
  } else {
    throw const FormatException('Choose SVG, PNG, Iconify JSON or a font.');
  }
  return out;
}

SKCanvasMap component(SKCanvasProject p, SKCanvasMap b) => {
      'format': 'bogan-component-1',
      'name': b['text'] == '' ? b['type'] : b['text'],
      'block': b,
      'assets': {
        for (final k in ['iconId', 'fontId'])
          if (b[k] != null) b[k] as String: p.assets[b[k]],
      },
    };
SKCanvasMap kit(SKCanvasProject p) => {
      'format': 'bogan-kit-1',
      'name': p.name,
      'version': '1.0.0',
      'items': p.layers.map((b) => component(p, b)).toList(),
      'styles': [],
    };
SKCanvasProject insertPackage(SKCanvasProject p, SKCanvasMap input) {
  final items =
      input['format'] == 'bogan-component-1' ? [input] : input['items'] as List;
  if (items.length > 100 || items.isEmpty)
    throw const FormatException('Choose a kit with 1–100 layers.');
  final next = p.copy();
  final remap = <String, String>{};
  for (final obj in items) {
    final b = Map<String, dynamic>.from(obj['block'])..['id'] = skLayerId();
    for (final k in ['iconId', 'fontId']) {
      final old = b[k];
      if (old == null) continue;
      final id = remap.putIfAbsent(old, skLayerId);
      next.assets[id] = obj['assets'][old];
      b[k] = id;
    }
    next.layers.add(b);
  }
  return next.copy();
}
