import 'package:flutter_test/flutter_test.dart';
import 'package:sk_canvas_zk_studios/studio.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';

void main() {
  for (final sample in SKScreenSample.values) {
    test('${sample.title} fits, exports and resets independently', () {
      final project = sample.create();
      expect(project.layers.length, greaterThan(5));
      for (final b in project.layers) {
        expect(b['x'], greaterThanOrEqualTo(0));
        expect(b['y'], greaterThanOrEqualTo(0));
        expect(b['x'] + b['w'], lessThanOrEqualTo(project.width));
        expect(b['y'] + b['h'], lessThanOrEqualTo(project.height));
      }
      expect(SKCanvasProject.decode(project.encode()).data, project.data);
      expect(modelSource(project), contains(project.name));
      project.layers.clear();
      expect(sample.create().layers, isNotEmpty);
    });
  }
}
