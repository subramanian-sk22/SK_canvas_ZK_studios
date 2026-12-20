// Launch the bundled visual editor without modifying the host Flutter project.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

Future<void> main(List<String> args) async {
  args = List.of(args);
  final compact = args.remove('--compact');
  const help =
      'dart run sk_canvas_zk_studios:studio [--compact] [chrome | device | apk | web]';
  if (args.length > 1 ||
      (args.isNotEmpty &&
          !['chrome', 'device', 'apk', 'web'].contains(args.first))) {
    stdout.writeln(help);
    return;
  }
  var target = args.isEmpty ? '' : args.first;
  if (target.isEmpty) {
    stdout.write(
        'SK_canvas_ZK_studios\n1  Open in Chrome\n2  Run on a connected device\n3  Build an Android test APK\nChoose [1–3, Enter for Chrome]: ');
    final choice = stdin.readLineSync()?.trim();
    target = switch (choice) {
      '1' || '' => 'chrome',
      '2' => 'device',
      '3' => 'apk',
      _ => ''
    };
    if (target.isEmpty) return;
  }
  final uri = await Isolate.resolvePackageUri(
      Uri.parse('package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart'));
  final sdk = File.fromUri(uri!).parent.parent;
  final temp = await Directory.systemTemp.createTemp('sk_canvas_');
  final app = Directory('${temp.path}/sk_canvas_studio');
  Future<void> flutter(List<String> command, {bool root = false}) async {
    final process = await Process.start('flutter', command,
        workingDirectory: root ? temp.path : app.path,
        runInShell: Platform.isWindows,
        mode: ProcessStartMode.inheritStdio);
    final result = await process.exitCode;
    if (result != 0)
      throw ProcessException(
          'flutter', command, 'Flutter command failed', result);
  }

  try {
    String? device;
    if (target == 'device') {
      await flutter(['devices'], root: true);
      stdout.write('Enter device ID from the list: ');
      device = stdin.readLineSync()?.trim();
      if (device == null || device.isEmpty) return;
    }
    final platforms = (target == 'chrome' || target == 'web')
        ? 'web'
        : target == 'apk'
            ? 'android'
            : 'android,ios,web,macos,linux,windows';
    await flutter([
      'create',
      '--empty',
      '--no-pub',
      '--platforms=$platforms',
      'sk_canvas_studio'
    ], root: true);
    final template =
        File('${sdk.path}/example/pubspec.yaml').readAsStringSync();
    if (!template.contains('path: ../'))
      throw StateError('Missing SDK path in example.');
    File('${app.path}/pubspec.yaml').writeAsStringSync(
        template.replaceFirst('path: ../', 'path: ${jsonEncode(sdk.path)}'));
    final example = Directory('${sdk.path}/example');
    for (final folder in ['lib', 'assets']) {
      final from = Directory('${example.path}/$folder');
      for (final file in from
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()) {
        final relative = file.path.substring(example.path.length);
        final dest = File('${app.path}$relative');
        dest.parent.createSync(recursive: true);
        file.copySync(dest.path);
      }
    }
    if (compact) {
      File('${app.path}/lib/main.dart').writeAsStringSync(
          "import 'compact.dart' as editor;\nvoid main() => editor.main();\n");
    }
    final gradle = File('${app.path}/android/build.gradle.kts');
    if (gradle.existsSync()) {
      File('${sdk.path}/example/sdk.gradle')
          .copySync('${app.path}/android/sdk.gradle');
      gradle.writeAsStringSync(
          'apply(from = "sdk.gradle")\n${gradle.readAsStringSync()}');
    }
    final manifest =
        File('${app.path}/android/app/src/main/AndroidManifest.xml');
    if (manifest.existsSync()) {
      manifest.writeAsStringSync(manifest
          .readAsStringSync()
          .replaceFirst('<application',
              '<uses-permission android:name="android.permission.INTERNET"/>\n    <application')
          .replaceFirst('android:label="sk_canvas_studio"',
              'android:label="SK Canvas Studio"'));
    }
    final mac = Directory('${app.path}/macos/Runner');
    if (mac.existsSync()) {
      for (final f in mac
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.entitlements'))) {
        var xml = f.readAsStringSync();
        for (final entitlement in [
          'network.client',
          'files.user-selected.read-write'
        ]) {
          final key = 'com.apple.security.$entitlement';
          if (!xml.contains(key))
            xml = xml.replaceFirst('</dict>', '<key>$key</key><true/></dict>');
        }
        f.writeAsStringSync(xml.replaceAll(
            RegExp(
                r'<key>com\.apple\.security\.files\.user-selected\.read-only</key>\s*<true\s*/>'),
            ''));
      }
    }
    try {
      await flutter(['pub', 'get', '--offline']);
    } on ProcessException {
      await flutter(['pub', 'get']);
    }
    if (target == 'web') {
      await flutter(['build', 'web', '--release', '--no-pub']);
      final output =
          Directory('sk_canvas_web_${DateTime.now().millisecondsSinceEpoch}')
            ..createSync();
      final build = Directory('${app.path}/build/web');
      for (final item in build
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()) {
        final file =
            File('${output.path}${item.path.substring(build.path.length)}');
        file.parent.createSync(recursive: true);
        item.copySync(file.path);
      }
      stdout.writeln('Web app ready to host at ${output.absolute.path}');
    } else if (target == 'apk') {
      final dest = File(
          'SK_canvas_ZK_studios-${DateTime.now().millisecondsSinceEpoch}.apk');
      await flutter(['build', 'apk', '--debug', '--no-pub']);
      await File('${app.path}/build/app/outputs/flutter-apk/app-debug.apk')
          .copy(dest.path);
      stdout.writeln('Test APK saved to ${dest.absolute.path}');
    } else {
      try {
        await flutter(['run', '--no-pub', '-d', device ?? 'chrome']);
      } on ProcessException {
        if (target != 'chrome') rethrow;
        stderr.writeln('Open the local URL printed by Flutter in a browser.');
        await flutter([
          'run',
          '--no-pub',
          '-d',
          'web-server',
          '--web-hostname',
          '127.0.0.1'
        ]);
      }
    }
  } finally {
    if (temp.existsSync()) await temp.delete(recursive: true);
  }
}
