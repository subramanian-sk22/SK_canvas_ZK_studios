import 'dart:convert';
import 'dart:math';

/// A JSON record used by the Studio file format.
typedef SKCanvasMap = Map<String, dynamic>;

/// Layer kinds supported by the design canvas.
const skCanvasTypes = [
  'Button',
  'Heading',
  'Text',
  'Card',
  'Field',
  'Shape',
  'Space',
];

/// Built-in paths in percentage coordinates.
const skCanvasPaths = {
  'Diamond': '50,0 100,50 50,100 0,50',
  'Hexagon': '20,0 80,0 100,50 80,100 20,100 0,50',
  'Triangle': '50,0 100,100 0,100',
  'Star': '50,0 62,35 100,36 70,59 81,100 50,76 19,100 30,59 0,36 38,35',
  'Arrow': '0,25 60,25 60,0 100,50 60,100 60,75 0,75',
};

/// Unique layer identifier, unrelated to authentication.
String skLayerId() =>
    'b${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

/// Create a layer with an editable style.
SKCanvasMap skLayer(String type, {String? text, int x = 24, int y = 24}) {
  final button = type == 'Button',
      shape = type == 'Shape',
      heading = type == 'Heading';
  return {
    'id': skLayerId(),
    'type': type,
    'x': x,
    'y': y,
    'text': text ??
        (shape || type == 'Space'
            ? ''
            : button
                ? 'Continue'
                : type),
    'w': shape
        ? 90
        : button
            ? 142
            : 258,
    'h': shape
        ? 90
        : type == 'Card'
            ? 110
            : 50,
    'font': heading ? 28 : 16,
    'align': button || shape ? 'center' : 'left',
    'fill': button
        ? '#5143CE'
        : shape
            ? '#FFB261'
            : '#ECEBFF',
    'ink': button ? '#FFFFFF' : '#252341',
    'shape': shape
        ? 'Circle'
        : button || type == 'Card' || type == 'Field'
            ? 'Rounded'
            : 'Box',
    'points': '0,0 80,0 100,50 80,100 0,100 15,50',
    'radius': 14,
    'look': heading || type == 'Text' || type == 'Space'
        ? 'Text'
        : type == 'Field'
            ? 'Outline'
            : 'Solid',
    'only': false,
    'icon': 'None',
    'message': 'Button tapped',
  };
}

/// A validated project. Make a copy before editing a saved revision.
class SKCanvasProject {
  final SKCanvasMap data;
  SKCanvasProject._(this.data);
  factory SKCanvasProject.blank({
    String name = 'My canvas',
    int width = 390,
    int height = 660,
  }) =>
      SKCanvasProject.fromJson({
        'name': name,
        'version': 3,
        'width': width,
        'height': height,
        'blocks': [],
      });

  factory SKCanvasProject.decode(String source) =>
      SKCanvasProject.fromJson(jsonDecode(source) as SKCanvasMap);
  factory SKCanvasProject.fromJson(SKCanvasMap input) {
    final m = jsonDecode(jsonEncode(input)) as SKCanvasMap;
    bool integer(dynamic v, [int min = 1, int max = 100000]) =>
        v is int && v >= min && v <= max;
    void require(bool valid, String message) {
      if (!valid) throw FormatException(message);
    }

    require(
      m['version'] == 3 &&
          m['name'] is String &&
          integer(m['width']) &&
          integer(m['height']) &&
          m['blocks'] is List,
      'Expected a SK_canvas_ZK_studios v3 project.',
    );
    require(
        m['background'] == null ||
            (m['background'] is String &&
                RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(m['background'])),
        'Invalid canvas color.');
    m['assets'] ??= <String, dynamic>{};
    final assets = m['assets'] as SKCanvasMap;
    for (final e in assets.entries) {
      final a = e.value;
      require(
        RegExp(r'^[A-Za-z0-9_-]{5,90}$').hasMatch(e.key) &&
            a is Map &&
            a['name'] is String &&
            a['data'] is String,
        'Invalid asset',
      );
      final src = a['data'] as String;
      require(
        src.length <= 4500000 &&
            ((a['kind'] == 'icon' &&
                    src.startsWith('data:image/png;base64,')) ||
                (a['kind'] == 'font' &&
                    RegExp(r'^data:font/(ttf|otf|woff2?);base64,')
                        .hasMatch(src))),
        'Unsupported asset format.',
      );
      base64Decode(src.split(',').last);
    }
    final ids = <String>{};
    final layers = <SKCanvasMap>[];
    for (final item in m['blocks'] as List) {
      final b = item as SKCanvasMap;
      b['id'] ??= skLayerId();
      require(
        b['id'] is String &&
            RegExp(r'^[A-Za-z0-9_-]{5,90}$').hasMatch(b['id']) &&
            ids.add(b['id']) &&
            skCanvasTypes.contains(b['type']),
        'Invalid or duplicate layer.',
      );
      require(
        integer(b['x'], -100000) &&
            integer(b['y'], -100000) &&
            integer(b['w']) &&
            integer(b['h']) &&
            integer(b['radius'], 0) &&
            integer(b['font'], 1, 2000),
        'Invalid layer dimensions.',
      );
      require(
        b['text'] is String &&
            b['text'].length <= 2000 &&
            b['message'] is String &&
            b['message'].length <= 2000 &&
            b['only'] is bool &&
            b['icon'] is String,
        'Invalid layer content.',
      );
      require(
        ['left', 'right', 'center'].contains(b['align']) &&
            [
              'Solid',
              'Raised',
              'Text',
              'Outline',
              'Tinted',
            ].contains(b['look']),
        'Invalid style.',
      );
      require(
        [
          'Box',
          'Rounded',
          'Circle',
          'Oval',
          'Pill',
          'Custom',
          ...skCanvasPaths.keys,
        ].contains(b['shape']),
        'Invalid shape.',
      );
      require(
        b['shape'] != 'Circle' || b['w'] == b['h'],
        'Circle needs equal sides.',
      );
      for (final k in ['ink', 'fill']) {
        require(
          b[k] is String && RegExp(r'^#[a-fA-F0-9]{6}$').hasMatch(b[k]),
          'Use a six-digit hex color.',
        );
      }
      if (b['shape'] == 'Custom') {
        final pairs = (b['points'] as String).trim().split(RegExp(r'\s+'));
        require(
          pairs.length >= 3 &&
              pairs.length <= 200 &&
              pairs.every(
                (s) =>
                    s.split(',').length == 2 &&
                    s.split(',').every((n) {
                      final d = double.tryParse(n);
                      return d != null && d >= 0 && d <= 100;
                    }),
              ),
          'Use 3–200 X,Y pairs from 0 to 100.',
        );
      }
      for (final k in ['font', 'icon']) {
        final id = b['${k}Id'];
        require(id == null || assets[id]?['kind'] == k, 'Missing $k asset.');
      }
      layers.add(b);
    }
    m['blocks'] = layers;
    return SKCanvasProject._(m);
  }
  List<SKCanvasMap> get layers => data['blocks'] as List<SKCanvasMap>;
  SKCanvasMap get assets => data['assets'] as SKCanvasMap;
  String get background => data['background'] ?? '#ffffff';
  double get width => (data['width'] as int).toDouble();
  double get height => (data['height'] as int).toDouble();
  String get name => data['name'];
  String encode() => jsonEncode(data);
  SKCanvasProject copy() => SKCanvasProject.fromJson(data);

  /// Generate an app entry point using this package as a dependency.
  String dartSource() {
    final payload = base64Encode(utf8.encode(encode()));
    return """import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
void main(){
  final project=SKCanvasProject.decode(utf8.decode(base64Decode('$payload')));
  runApp(MaterialApp(home:Scaffold(body:SafeArea(child:InteractiveViewer(
    constrained:false,child:SKCanvas(project:project))))));
}
""";
  }
}
