// MIT License
//
// Copyright (c) 2026 K. Subramanian
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'project.dart';

/// Icons understood by both the Flutter and browser project formats.
const skCanvasIcons = <String, IconData?>{
  'None': null,
  'Settings': Icons.settings,
  'Home': Icons.home,
  'Add': Icons.add,
  'Save': Icons.save,
  'Favorite': Icons.favorite,
  'Search': Icons.search,
  'Back': Icons.arrow_back,
  'Next': Icons.arrow_forward,
  'Play': Icons.play_arrow,
  'Menu': Icons.menu,
  'Close': Icons.close,
  'Star': Icons.star,
  'Edit': Icons.edit,
  'Download': Icons.download,
};

Color _color(String s) => Color(int.parse('ff${s.substring(1)}', radix: 16));
double _num(dynamic v) => (v as num).toDouble();

class _Path extends CustomClipper<Path> {
  final SKCanvasMap layer;
  _Path(this.layer);
  @override
  Path getClip(Size size) {
    final s = layer['shape'], r = Offset.zero & size;
    if (s == 'Circle' || s == 'Oval') return Path()..addOval(r);
    final String? points = s == 'Custom' ? layer['points'] : skCanvasPaths[s];
    if (points != null) {
      return Path()
        ..addPolygon(
          points.trim().split(RegExp(r'\s+')).map((pair) {
            final xy = pair.split(',');
            return Offset(
              double.parse(xy.first) * size.width / 100,
              double.parse(xy.last) * size.height / 100,
            );
          }).toList(),
          true,
        );
    }
    final radius = s == 'Rounded'
        ? _num(layer['radius'])
        : s == 'Pill'
            ? size.shortestSide / 2
            : 0.0;
    return Path()
      ..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
  }

  @override
  bool shouldReclip(_Path oldClipper) => true;
}

class _Stroke extends CustomPainter {
  final _Path path;
  final Color color;
  _Stroke(this.path, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path.getClip(size), paint);
  }

  @override
  bool shouldRepaint(_Stroke oldDelegate) => true;
}

/// Render any SK_canvas_ZK_studios project as Flutter widgets with editable fields and actions.
class SKCanvas extends StatefulWidget {
  final SKCanvasProject project;
  final ValueChanged<SKCanvasMap>? onAction;
  final void Function(String id, String text)? onField;
  const SKCanvas({
    super.key,
    required this.project,
    this.onAction,
    this.onField,
  });
  @override
  State<SKCanvas> createState() => _CanvasState();
}

class _CanvasState extends State<SKCanvas> {
  final Set<String> fonts = {};
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(SKCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    load();
  }

  void load() {
    for (final e in widget.project.assets.entries) {
      if (e.value['kind'] == 'font' && fonts.add(e.key)) {
        final bytes = base64Decode((e.value['data'] as String).split(',').last);
        final loader = FontLoader('SKCanvas_${e.key}')
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        loader.load().then(
          (_) {
            if (mounted) setState(() {});
          },
          onError: (Object _) {
            fonts.remove(e.key);
          },
        );
      }
    }
  }

  Widget tile(SKCanvasMap b) {
    final ink = _color(b['ink']), fill = _color(b['fill']);
    final t = b['type'], look = b['look'], icon = skCanvasIcons[b['icon']];
    final align = b['align'] == 'center'
        ? Alignment.center
        : b['align'] == 'right'
            ? Alignment.centerRight
            : Alignment.centerLeft;
    final style = TextStyle(
      color: ink,
      fontSize: _num(b['font']),
      fontFamily: b['fontId'] == null ? null : 'SKCanvas_${b["fontId"]}',
      fontWeight: t == 'Heading'
          ? FontWeight.w800
          : t == 'Button' || t == 'Card'
              ? FontWeight.w600
              : FontWeight.normal,
    );
    final asset = widget.project.assets[b['iconId']];
    final iconSize = math.min(
      math.min(_num(b['w']), _num(b['h'])),
      _num(b['font']) * 1.35,
    );
    final label = b['only'] ? '' : b['text'] as String;
    final textAlign = TextAlign.values.byName(b['align']);
    Widget content = t == 'Field'
        ? TextField(
            style: style,
            textAlign: textAlign,
            onChanged: (v) => widget.onField?.call(b['id'], v),
            decoration: InputDecoration(
              hintText: label,
              isCollapsed: true,
              border: InputBorder.none,
            ),
          )
        : Text(label, style: style, textAlign: textAlign);
    if (asset != null || icon != null) {
      final image = asset == null
          ? Icon(icon, color: ink, size: iconSize)
          : Image.memory(
              base64Decode((asset['data'] as String).split(',').last),
              width: iconSize,
              height: iconSize,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.broken_image),
            );
      content = Row(
        mainAxisSize: t == 'Field' ? MainAxisSize.max : MainAxisSize.min,
        children: [
          image,
          if (label.isNotEmpty || t == 'Field') ...[
            const SizedBox(width: 5),
            Flexible(child: content),
          ],
        ],
      );
    }
    final path = _Path(b);
    final background = look == 'Outline' || look == 'Text'
        ? Colors.transparent
        : look == 'Tinted'
            ? fill.withAlpha(36)
            : fill;
    Widget body = Container(
      color: background,
      alignment: align,
      padding: EdgeInsets.all(
        t == 'Card'
            ? 12
            : t == 'Field'
                ? 8
                : 0,
      ),
      child: content,
    );
    if (look == 'Outline') {
      body = CustomPaint(
        foregroundPainter: _Stroke(path, t == 'Field' ? ink : fill),
        child: body,
      );
    }
    if (t == 'Button') {
      body = Semantics(
        button: true,
        label: b['text'],
        child: InkWell(
          onTap: () {
            if (widget.onAction != null) {
              widget.onAction!(b);
              return;
            }
            ScaffoldMessenger.maybeOf(context)
                ?.showSnackBar(SnackBar(content: Text(b['message'])));
          },
          child: body,
        ),
      );
    }
    return Positioned(
      key: ValueKey(b['id']),
      left: _num(b['x']),
      top: _num(b['y']),
      width: _num(b['w']),
      height: _num(b['h']),
      child: IgnorePointer(
        ignoring: t != 'Button' && t != 'Field',
        child: PhysicalShape(
          clipper: path,
          color: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          elevation: look == 'Raised' ? 4 : 0,
          child: Material(type: MaterialType.transparency, child: body),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.project.width,
        height: widget.project.height,
        child: ColoredBox(
          color: _color(widget.project.background),
          child: Stack(children: widget.project.layers.map(tile).toList()),
        ),
      );
}
