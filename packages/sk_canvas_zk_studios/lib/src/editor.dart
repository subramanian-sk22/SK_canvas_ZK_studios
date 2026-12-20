import 'package:flutter/material.dart';

import 'canvas.dart';
import 'project.dart';

/// Drag and resize layers. Wrap in a FittedBox to fit smaller screens.
/// The parent owns the selected index and commits completed edits.
class SKCanvasEditor extends StatefulWidget {
  final SKCanvasProject project;
  final int selected;
  final ValueChanged<int> onSelect;
  final ValueChanged<SKCanvasProject> onChanged;
  const SKCanvasEditor({
    super.key,
    required this.project,
    required this.selected,
    required this.onSelect,
    required this.onChanged,
  });
  @override
  State<SKCanvasEditor> createState() => _EditorState();
}

class _EditorState extends State<SKCanvasEditor> {
  SKCanvasProject? draft;
  Offset sum = Offset.zero;
  int active = -1;
  @override
  void didUpdateWidget(SKCanvasEditor old) {
    super.didUpdateWidget(old);
    if (old.project != widget.project) draft = null;
  }

  void begin(int i) {
    active = i;
    sum = Offset.zero;
    draft = widget.project.copy();
    widget.onSelect(i);
  }

  void drag(DragUpdateDetails details, int dx, int dy) {
    if (draft == null) return;
    sum += details.delta;
    final b = draft!.layers[active], before = widget.project.layers[active];
    final x = sum.dx.round(), y = sum.dy.round();
    if (dx == 0 && dy == 0) {
      b['x'] = (before['x'] + x).clamp(-100000, 100000).toInt();
      b['y'] = (before['y'] + y).clamp(-100000, 100000).toInt();
    } else {
      b['w'] = (before['w'] + dx * x).clamp(1, 100000).toInt();
      b['h'] = (before['h'] + dy * y).clamp(1, 100000).toInt();
      if (b['shape'] == 'Circle') {
        final side = dx == 0 || dy != 0 && y.abs() > x.abs() ? b['h'] : b['w'];
        b['w'] = side;
        b['h'] = side;
      }
      if (dx < 0)
        b['x'] =
            (before['x'] + before['w'] - b['w']).clamp(-100000, 100000).toInt();
      if (dy < 0)
        b['y'] =
            (before['y'] + before['h'] - b['h']).clamp(-100000, 100000).toInt();
    }
    setState(() {});
  }

  Widget target(int i, SKCanvasMap b, int dx, int dy) {
    final handle = dx != 0 || dy != 0;
    final left = (b['x'] as int).toDouble(), top = (b['y'] as int).toDouble();
    final w = (b['w'] as int).toDouble(), h = (b['h'] as int).toDouble();
    return Positioned(
      key: ValueKey('${b["id"]}:$dx:$dy'),
      left: handle ? left + w * (dx + 1) / 2 - 7 : left,
      top: handle ? top + h * (dy + 1) / 2 - 7 : top,
      width: handle ? 14 : w,
      height: handle ? 14 : h,
      child: MouseRegion(
        cursor: handle ? SystemMouseCursors.precise : SystemMouseCursors.move,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onSelect(i),
          onPanStart: (_) => begin(i),
          onPanUpdate: (d) => drag(d, dx, dy),
          onPanCancel: () => setState(() => draft = null),
          onPanEnd: (_) {
            final next = draft;
            setState(() => draft = null);
            if (next != null) widget.onChanged(next);
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: handle ? Colors.white : null,
              border: widget.selected == i
                  ? Border.all(color: const Color(0xff6654db), width: 2)
                  : b['type'] == 'Space'
                      ? Border.all(color: Colors.black26)
                      : null,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = draft ?? widget.project, i = widget.selected;
    return SizedBox(
      width: p.width,
      height: p.height,
      child: Stack(
        children: [
          IgnorePointer(child: SKCanvas(project: p)),
          for (int j = 0; j < p.layers.length; j++)
            target(j, p.layers[j], 0, 0),
          if (i >= 0 && i < p.layers.length)
            for (int dx = -1; dx <= 1; dx++)
              for (int dy = -1; dy <= 1; dy++)
                if (dx != 0 || dy != 0) target(i, p.layers[i], dx, dy),
        ],
      ),
    );
  }
}
