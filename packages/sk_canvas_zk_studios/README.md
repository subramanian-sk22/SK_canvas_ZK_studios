# SK_canvas_ZK_studios

Build free-position screens in Flutter from SK_canvas_ZK_studios v3 JSON or construct layers in Dart. The SDK contains Flutter widgets and a project model. No server or WebView is required.

## Launch the visual editor (0.3.0)

Choose any of five reusable starter screens: Sign in, Dashboard, Product, Profile or Study room. Each fixed sample is 390 × 844 logical pixels and opens a fresh editable copy. The Samples button reopens the gallery. A blank canvas with a custom size remains available. Samples are visual mockups; authentication, purchasing and other business logic are not connected.

In an existing Flutter project that depends on this package, run the command below. Adding the dependency alone does not open an app.

```bash
dart run sk_canvas_zk_studios:studio
```

Select Chrome, a connected device, or a debug Android APK. The launcher builds the bundled example in a temporary folder using Flutter on PATH. Pass chrome, device, apk or web to skip the menu. The apk and web commands save the output in your current folder. Use Android SDK API 36 or later for Android. For iOS configure Xcode signing.

1. Pick a phone, tablet, desktop or custom size.
2. Drag or tap components, move them and resize with handles. Select Fill, Text or Canvas color and choose a color visually.
3. Press Code to preview, copy or download a standalone Flutter main.dart, a Dart model or JSON. Save JSON to reopen the design. In-memory changes are lost on exit.
4. Paste main.dart into a new Flutter app with Material icons enabled. The screen scales as a unit. Add your own navigation and business logic.

The compact editor uses the example's plugins. Importing the renderer in your app does not require those plugins. The full team Studio is separate.

## Installation from pub.dev

Once the package is published, run the following in a Flutter app.

```bash
flutter pub add sk_canvas_zk_studios
```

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
