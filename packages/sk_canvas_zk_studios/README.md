# SK_canvas_ZK_studios

Build a screen visually, preview it, and export standalone Flutter source. Version 0.4.0 launches the full Flutter Studio editor by default.

## Start in Chrome

Run these commands in an existing Flutter project with Flutter on your PATH.

```bash
flutter pub add sk_canvas_zk_studios:^0.4.0
dart run sk_canvas_zk_studios:studio chrome
```

Run without a target for an interactive menu. Use `device` for a connected Flutter device, `apk` for a debug Android APK or `web` for a web release build. To keep using the smaller editor, run `dart run sk_canvas_zk_studios:studio --compact chrome`.

1. Choose Sign in, Dashboard, Product, Profile, Study room or a blank canvas.
2. Drag layers into place. Adjust colors, dimensions, fonts and icons in the properties panel.
3. Preview the design. Use **View code** to copy Flutter source, Dart data or JSON.
4. Save your JSON before closing. Browser drafts depend on the browser profile and origin, which may change between launches.

The launcher creates a temporary Flutter project with its own plugin dependencies. Initial setup may require network access. The Android build uses API 36 or newer. Device targets require the corresponding Flutter toolchain.

## Local and connected features

The package includes the full Studio client, component kits, local asset imports, five templates and code generation. Generated Flutter screens preserve layout and example interactions. Add navigation and application logic in your app.

Team workspaces, the shared marketplace, server-backed web exports and private deployments require a separate compatible Node.js service. Browser clients must be served from its origin. See the [team setup guide](https://github.com/subramanian-sk22/SK_canvas_ZK_studios#team-collaboration-and-hosting). The server and private data are excluded from this package.

## Local dependency

From the included Studio folder, the dependency is:

~~~yaml
dependencies:
  flutter:
    sdk: flutter
  sk_canvas_zk_studios:
    path: ../packages/sk_canvas_zk_studios
~~~

For another application, use the relative path to this directory and run flutter pub get. Enable uses-material-design in your Flutter app.

## Render a screen

~~~dart
import 'package:flutter/material.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';

void main() {
  final design = SKCanvasProject.blank()
    ..layers.add(skLayer('Heading', text: 'Hello'))
    ..layers.add(skLayer('Button', text: 'Continue', y: 108));
  runApp(MaterialApp(home: Scaffold(body: Center(
    child: FittedBox(child: SKCanvas(
      project: design,
      onAction: (layer) => debugPrint(layer['id']),
      onField: (id, value) => debugPrint('Field changed'),
    )),
  ))));
}
~~~

## Edit a screen

Use SKCanvasEditor inside a StatefulWidget with project, selected, onSelect and onChanged. Store each returned project as a new revision. The editor supplies drag handles. Keep action handlers and business logic in the host app. Layers use integer x, y, w and h values in logical pixels. Circle width and height must match.

Use project.encode() to store JSON. SKCanvasProject.decode validates a saved project. Use project.copy() to validate after manual changes. SKCanvasProject.dartSource() generates an example entry point importing this package. Only include assets you can redistribute. Test font and icon behavior on target platforms.

See example/lib/main.dart and test/sk_canvas_zk_studios_test.dart. The MIT license covers this package and its example.
