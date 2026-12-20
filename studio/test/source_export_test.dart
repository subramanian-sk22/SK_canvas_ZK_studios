import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:sk_canvas_zk_studios_app/source_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Standalone Flutter uses bundled renderer and literal layer text', () async {
    final project = SKCanvasProject.blank()
      ..layers.add(skLayer('Button', x: 72, y: 547, text: r'தமிழ் "$price"'));
    final source = flutterSource(project, await rootBundle.loadString(rendererAsset));
    expect(source, contains('void main()'));
    expect(source, contains(modelSource(project)));
    expect(source, contains(r'\$price'));
    expect(source, contains('"x": 72'));
    expect(source, isNot(contains("import 'project.dart'")));
    expect(source, isNot(contains("import 'package:sk_canvas_zk_studios/")));
  });
}
