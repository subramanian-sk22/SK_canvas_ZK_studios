// Run from studio with dart tool/export.dart input.json output-directory
import 'dart:io';
import 'dart:isolate';
import 'package:sk_canvas_zk_studios/src/project.dart';
import '../lib/source_export.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('Usage: dart tool/export.dart canvas.json output-directory');
    exitCode = 64;
    return;
  }
  final p = SKCanvasProject.decode(await File(args.first).readAsString());
  final uri = await Isolate.resolvePackageUri(
    Uri.parse('package:sk_canvas_zk_studios/src/canvas.dart'),
  );
  final renderer = await File.fromUri(uri!).readAsString();
  final dir = Directory(args.last)..createSync(recursive: true);
  final files = {
    'main.dart': flutterSource(p, renderer),
    'canvas_model.dart': modelSource(p),
  };
  for (final name in files.keys) {
    if (File('${dir.path}/$name').existsSync()) {
      throw StateError('Choose an empty directory. $name already exists.');
    }
  }
  for (final entry in files.entries) {
    File('${dir.path}/${entry.key}').writeAsStringSync(entry.value);
  }
}
