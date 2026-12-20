import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:sk_canvas_zk_studios_example/full/main.dart';
import 'package:sk_canvas_zk_studios_example/full/team.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Independent edits merge, same-property edits conflict', () {
    final p = SKCanvasProject.blank()..layers.add(skLayer('Button'));
    final a = p.copy(), b = p.copy();
    a.layers[0]['x'] = 60;
    b.layers[0]['y'] = 80;
    final merged = merge(p, a, b);
    expect(merged.layers[0]['x'], 60);
    expect(merged.layers[0]['y'], 80);
    b.layers[0]['x'] = 70;
    expect(() => merge(p, a, b), throwsStateError);
  });
  testWidgets('Launch picker rotates phone and keeps drafts undoable',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = SKCanvasProject.blank(name: 'Original');
    SharedPreferences.setMockInitialValues({'local-project': initial.encode()});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
        SKCanvasZKStudios(initial: initial, prefs: prefs, welcome: true));
    await tester.pumpAndSettle();
    expect(find.text('Resume Original'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Rotate'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rotate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start designing'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.widget<SKCanvas>(find.byType(SKCanvas)).project.width, 844);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(tester.widget<SKCanvas>(find.byType(SKCanvas)).project.name,
        'Original');
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Editor inserts a button and opens interactive preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      SKCanvasZKStudios(initial: SKCanvasProject.blank(), prefs: prefs),
    );
    await tester.tap(find.text('Button'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SKCanvas),
        matching: find.text('Continue'),
      ),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(SnackBar), matching: find.text('Button tapped')),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
