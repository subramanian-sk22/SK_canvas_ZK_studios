import 'package:flutter/services.dart';
import 'package:sk_canvas_zk_studios/studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:sk_canvas_zk_studios_example/compact.dart' as app;

void main() {
  testWidgets('Ready-made sample opens as an editable copy', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    app.main();
    await tester.pumpAndSettle();
    final picker = find.byType(AlertDialog);
    expect(find.text('Ready-made screens'), findsOneWidget);
    await tester.tap(find
        .descendant(
            of: picker,
            matching: find.widgetWithText(OutlinedButton, 'Sign in'))
        .first);
    await tester.pumpAndSettle();
    final design = tester.widget<SKCanvas>(find.byType(SKCanvas)).project;
    expect(design.name, 'Sign in');
    expect(design.layers.length, greaterThan(5));
    await tester.tap(find.text('Samples'));
    await tester.pumpAndSettle();
    expect(find.text('Ready-made screens'), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(1260, 840)]) {
    testWidgets('Design, recolor and generate code at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() => rootBundle.loadString(rendererAsset));
      app.main();
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
      }

      await tap('Start designing');
      await tap('Button');
      SKCanvasProject design() =>
          tester.widget<SKCanvas>(find.byType(SKCanvas)).project;
      final old = design().layers.single['fill'];
      await tap('Fill');
      await tester.tap(find
          .byWidgetPredicate((w) => w is InkWell && w.child is Container)
          .last);
      await tester.pumpAndSettle();
      await tap('Apply');
      expect(design().layers.single['fill'], isNot(old));
      await tap('Code');
      for (int i = 0;
          i < 25 && find.text('main.dart').evaluate().isEmpty;
          i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
      }
      expect(find.text('main.dart'), findsOneWidget);
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
        return null;
      });
      addTearDown(() =>
          messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tap('Copy');
      expect(copied, contains('void main()'));
      expect(copied, contains(design().layers.single['fill']));
      await tap('Dart model');
      expect(find.text('canvas_model.dart'), findsOneWidget);
      await tap('Copy');
      expect(copied, contains('const canvasModel'));
      expect(copied, isNot(contains('void main()')));
      await tap('JSON');
      await tap('Copy');
      expect(copied, design().encode());
      expect(find.text('canvas.json'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
