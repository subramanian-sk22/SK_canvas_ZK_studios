import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';

void main() {
  test('Round trip preserves independent layers', () {
    final p = SKCanvasProject.blank()
      ..layers.add(skLayer('Button'))
      ..layers.add(skLayer('Button', x: 180));
    final q = SKCanvasProject.decode(p.encode());
    expect(q.layers[1]['x'], 180);
    q.layers.first['w'] = 0;
    expect(q.copy, throwsFormatException);
    expect(p.layers.first['w'], 142);
  });
  testWidgets('Action callback receives the tapped layer', (tester) async {
    final p = SKCanvasProject.blank(height: 240)
      ..layers.add(skLayer('Button', text: 'Run'));
    String? value;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SKCanvas(project: p, onAction: (b) => value = b['text']),
        ),
      ),
    );
    await tester.tap(find.text('Run'));
    expect(value, 'Run');
  });
  testWidgets('Dragging changes one position', (tester) async {
    final p = SKCanvasProject.blank(height: 240)..layers.add(skLayer('Button'));
    SKCanvasProject? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SKCanvasEditor(
            project: p,
            selected: 0,
            onSelect: (_) {},
            onChanged: (q) => changed = q,
          ),
        ),
      ),
    );
    await tester.timedDrag(
      find.text('Continue'),
      const Offset(70, 0),
      const Duration(milliseconds: 400),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(changed?.layers.first['x'], greaterThan(24));
    expect(p.layers.first['x'], 24);
  });
}
