# SK_canvas_ZK_studios

**Design freely. Generate code. Build anywhere.**

A visual development framework and Flutter UI builder for creating free-position interfaces, reusable components and portable Flutter source code.

**Version 0.4.0** · Flutter · Dart · Node.js · MIT-licensed SDK

## Quick start

Clone the repository and launch the visual editor. Have Flutter on your PATH before running these commands.

```bash
git clone https://github.com/subramanian-sk22/SK_canvas_ZK_studios.git
cd SK_canvas_ZK_studios

flutter doctor -v
bash Start-Builder.command
```

Choose Chrome (1), a connected Flutter device (2), or an Android test APK (3). Choose a screen size or one of the built-in samples when the editor opens.

> Already have the source on your Mac? Open your existing project folder and run the launcher without cloning another copy.

```bash
cd ~/Documents/ChatGPT/BOGAN/SK_canvas_ZK_studios
bash Start-Builder.command chrome
```

### Run, build and test

Run these commands from the repository root.

| Goal | Bash command |
| --- | --- |
| Packaged Studio in Chrome | `bash Start-Builder.command chrome` |
| Packaged Studio on a connected device | `bash Start-Builder.command device` |
| Build packaged Studio Android test APK | `bash Start-Builder.command apk` |
| Build packaged Studio for web hosting | `bash Start-Builder.command web` |
| Full Studio in Chrome | `bash Start-Web.command` |
| Full Studio on macOS | `bash Start-Studio.command` |
| Full Studio with local team server | `bash Start-Team.command` |
| Server regression tests | `node server/test.js` |
| SDK release checks | `bash publish.sh check` |

The full Studio preparation script generates missing Flutter platform runners while retaining the checked-in Dart source. The package launcher creates a temporary Flutter app and copies the included example into it. Neither launcher publishes a package or deploys it remotely.

### Install as a Flutter dependency

From an existing Flutter application, install the available hosted package and launch the full editor (0.4.0 or later).

```bash
flutter pub add sk_canvas_zk_studios:^0.4.0
dart run sk_canvas_zk_studios:studio
```

The hosted version can differ from the repository version. Check the [pub.dev package listing](https://pub.dev/packages/sk_canvas_zk_studios). To develop against the uncommitted or unreleased SDK, use a local path dependency.

## Table of contents

- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
- [Design workflow](#design-workflow)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Export and run your own application](#export-and-run-your-own-application)
- [Use the SDK in Flutter code](#use-the-sdk-in-flutter-code)
- [Team collaboration and hosting](#team-collaboration-and-hosting)
- [Development and contributions](#development-and-contributions)
- [Release history](#release-history)
- [Publish an update](#publish-an-update)
- [Verification and limitations](#verification-and-limitations)
- [License](#license)

## Overview

SK_canvas_ZK_studios helps developers move from a visual idea to a working Flutter UI. Position components anywhere on a canvas, adjust their dimensions in logical pixels, customize styles and preview interactions before generating source.

The project has three related parts.

| Part | Purpose |
| --- | --- |
| Compact Builder | Lightweight local editor bundled as the SDK example. Launch from the terminal to design and export without a team server. |
| Full Studio | Flutter editor with local draft persistence, asset imports, kits, component sharing and optional team tools. |
| Reusable SDK | Dart project validation, native Flutter rendering, drag-and-drop editing, built-in samples and source export utilities. |

A separate, optional Node.js service handles user accounts, workspaces, revision synchronization, shared kits and private HTML releases. The editor and standalone Flutter exports can be used locally without that service.

## Features

| Area | Capabilities |
| --- | --- |
| Visual design | Drag-and-drop insertion, independent positioning, eight resize handles, layer order and undo. |
| Screen sizes | Phone, compact phone, tablet, desktop and custom numerical dimensions. |
| Components | Buttons, headings, text, cards, fields, shapes and spacing layers. |
| Styling | Visual fill, text and canvas color pickers, numerical font size and radius, alignment, shape and style controls. |
| Shapes | Box, rounded rectangle, pill, circle, oval, diamond, hexagon, triangle, star, arrow and custom polygon. |
| Templates | Sign in, Dashboard, Product, Profile and Study room, each opened as an editable copy. |
| Preview | Tap buttons and enter field values in the rendered UI. |
| Export | Standalone Flutter app, Dart model and JSON. The full Studio also supports server-backed HTML, React and Vue adapters. |
| Assets and kits | In full Studio, import supported fonts, PNG, standalone SVG and simple Iconify JSON. Save shareable components and reusable kits. |
| Team tools | Server-managed workspaces, owner/editor/viewer roles, shared design revisions, cursor presence, kit browsing and private HTML releases. |

The templates are visual starting points. Application-specific authentication, checkout, persistence and navigation must be implemented by the developer.

## Requirements

| Dependency | Requirement |
| --- | --- |
| Flutter and Dart | SDK declares Flutter 3.24+ and Dart 3.5+ below 4.0. Use a compatible Flutter release and check resolved dependencies. |
| Python | Python 3 for full Studio platform preparation. |
| Node.js | Version 22 or later for the optional team service and its tests. No separate npm dependency installation is required. |
| Web | Chrome and Flutter web tooling. |
| Android | JDK, Gradle and Android SDK API 36 or later for current plugin builds. |
| Apple targets | macOS and Xcode for native Apple builds. Configure signing for iOS. |
| Windows and Linux | Corresponding host platform and Flutter desktop toolchain for exported apps or compact builder device builds. |

Run `flutter doctor -v` and `flutter devices` to validate the toolchain. Network access may be required to fetch dependencies and Flutter build artifacts.

## Design workflow

```mermaid
flowchart TD
    S["Choose a screen or template"] --> E["Insert, drag and resize layers"]
    E --> P["Adjust properties and colors"]
    P --> V["Preview interactions"]
    V --> C["Generate code"]
    C --> F["Flutter main.dart"]
    C --> D["Dart model"]
    C --> J["JSON project"]
    F --> A["Run in a Flutter app"]
    J --> E
```

1. Start the compact editor or full Studio.
2. Choose a screen size or select a sample. Templates retain their original 390 × 844 logical-pixel layout.
3. Add components by tapping the palette or dragging them onto the canvas.
4. Select a layer to edit X, Y, width, height, font size, shape, radius and colors. Press Enter or Done after entering a numerical value. Circles use equal width and height.
5. Preview the screen and test button messages and input fields.
6. Select Code or Export to copy or download the generated source.
7. Save JSON if you want to reopen and edit the layout later.

In full Studio, the side panels move into drawers on narrow screens. Its local draft is stored using device or browser preferences. The compact editor is temporary, so save the JSON before closing it.

## Architecture

### System overview

```mermaid
flowchart TD
    User["Designer or developer"] --> Compact["Compact Builder"]
    User --> Studio["Full Studio"]
    Compact --> SDK["Flutter SDK"]
    Studio --> SDK
    SDK --> Model["Validated canvas model"]
    Model --> Render["Native Flutter renderer"]
    Model --> Code["Source generator"]
    Code --> Output["Flutter, Dart and JSON files"]
    Studio --> Local["Local draft storage"]
    Studio --> API["Optional Node.js team API"]
    API --> Store["JSON workspace database"]
    API --> Web["HTML, React and Vue adapters"]
```

| Layer | Responsibility | Main implementation |
| --- | --- | --- |
| Project model | Validate v3 project JSON, geometry, styles, layer identity and asset references. | [project.dart](packages/sk_canvas_zk_studios/lib/src/project.dart) |
| Renderer | Render project layers as Flutter widgets, paths, fonts, icons and interactive fields. | [canvas.dart](packages/sk_canvas_zk_studios/lib/src/canvas.dart) |
| Editing | Selection, dragging and resizing with validated project updates. | [editor.dart](packages/sk_canvas_zk_studios/lib/src/editor.dart) |
| Shared editor tools | Screen presets, color picker and code preview. | [studio_controls.dart](packages/sk_canvas_zk_studios/lib/src/studio_controls.dart) |
| Source generation | Convert validated projects to Dart data and self-contained Flutter source. | [source_export.dart](packages/sk_canvas_zk_studios/lib/src/source_export.dart) |
| Full Studio | Editor state, local persistence, files, assets, styles and collaboration UI. | [studio/lib/](studio/lib/) |
| Team service | Authentication, access checks, revisions, kits, deployment and web adapters. | [server/](server/) |

### How source generation works

The canvas model stores numerical coordinates, dimensions, style properties and an asset map in portable JSON. Both the interactive preview and standalone Flutter generator use the same renderer, which helps keep their visual behavior aligned.

The Flutter generator embeds the project data and rendering logic in a single `main.dart`. The generated source can run in an ordinary Flutter application without the Studio SDK or server. The renderer is bundled as `canvas_source.txt` for export. It must match the canonical `canvas.dart` source.

The generated UI scales as a unit to fit its viewport. Its free-position coordinates are preserved. Adaptive layouts, application routes, state management and business logic can be added in the destination app.

### How team synchronization works

The client communicates with a host-controlled Node.js service through JSON requests to `POST /api`. A successful workspace write creates a new revision.

```mermaid
sequenceDiagram
    participant A as Editor
    participant API as Team server
    participant B as Collaborator
    A->>API: Write project with base revision
    API->>API: Validate role and revision, persist
    API-->>A: New revision
    B->>API: Poll workspace and presence
    API-->>B: Updated revision or state
    B->>API: Read project if changed
    API-->>B: Latest project
```

The client can merge independent changes. Conflicting changes pause synchronization so the user can keep a backup and reload. This implementation uses revision checks and polling. It is not a CRDT or operation-based concurrent editor.

## Project structure

| Path | What belongs here |
| --- | --- |
| [packages/sk_canvas_zk_studios/](packages/sk_canvas_zk_studios/) | Reusable SDK and pub.dev package. |
| [packages/sk_canvas_zk_studios/bin/](packages/sk_canvas_zk_studios/bin/) | Terminal launcher executable. |
| [packages/sk_canvas_zk_studios/lib/src/](packages/sk_canvas_zk_studios/lib/src/) | Model, renderer, editor, samples and source generator. |
| [packages/sk_canvas_zk_studios/example/](packages/sk_canvas_zk_studios/example/) | Compact visual builder and its tests. |
| [packages/sk_canvas_zk_studios/test/](packages/sk_canvas_zk_studios/test/) | SDK regression tests. |
| [studio/](studio/) | Full Flutter Studio, bundled assets, tests and export command. |
| [server/](server/) | Optional Node.js backend, validation, hosting and regression tests. |
| [examples/study_room/](examples/study_room/) | Example canvas JSON, Dart model and standalone Flutter app source. |
| [.github/workflows/flutter.yml](.github/workflows/flutter.yml) | GitHub Actions build and validation workflow. |
| [prepare.sh](prepare.sh), [Start-Builder.command](Start-Builder.command) | Platform setup and launch scripts. |
| [create-app.sh](create-app.sh), [publish.sh](publish.sh) | Application generation and package publication scripts. |
| [VERIFY.md](VERIFY.md) | Historical test results and outstanding verification. |

Generated platform runners, build outputs, local databases and credentials are ignored by Git.

## Export and run your own application

| Format | Purpose |
| --- | --- |
| `main.dart` | Standalone Flutter UI with the canvas model and renderer embedded. |
| `canvas_model.dart` | Dart map representing the visual design, for use as data. |
| `canvas.json` | Portable design project for reimport into Studio. |
| `.bcomponent` / `.bkit` | Reusable component and component-based kit files in full Studio. |
| HTML / React / Vue | Server-backed web representations generated through full Studio after sign-in. |

### Create a Flutter project from your downloaded design

From the repository root, pass your downloaded `main.dart` and a new destination directory.

```bash
bash create-app.sh "$HOME/Downloads/main.dart" "$HOME/Desktop/my_canvas_app"

cd "$HOME/Desktop/my_canvas_app"
flutter run -d chrome
```

Use `flutter run -d macos` for native execution on a Mac. Choose a different configured device with `flutter devices`. On Windows or Linux, use that platform's compatible desktop build environment.

To try the bundled Study room example without exporting a design first, run `bash create-app.sh` from the repository root. The default destination is `~/Desktop/study_room_app`. The script refuses to overwrite an existing destination.

### Convert JSON directly from the command line

```bash
bash prepare.sh web

(cd studio && dart tool/export.dart ../examples/study_room/canvas.json ../generated)
```

The exporter writes a Flutter entry point and Dart model to the specified directory. Use an empty destination to avoid overwriting existing files.

## Use the SDK in Flutter code

In a Flutter app, add `sk_canvas_zk_studios` as a dependency. The full Studio already uses a path dependency pointing to the reusable package.

```dart
import 'package:flutter/material.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';

void main() {
  final project = SKCanvasProject.blank()
    ..layers.add(skLayer('Heading', text: 'Hello, Studio'))
    ..layers.add(skLayer('Button', text: 'Continue', y: 108));

  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: FittedBox(
            child: SKCanvas(
              project: project,
              onAction: (layer) => debugPrint(layer['id']),
              onField: (id, value) => debugPrint('Field changed'),
            ),
          ),
        ),
      ),
    ),
  );
}
```

Enable Material icons with `uses-material-design: true` in the application's pubspec. To build a custom editor instead of rendering only, use `SKCanvasEditor` with the selected-layer index and change callbacks. See the [SDK README](packages/sk_canvas_zk_studios/README.md) for details.

## Team collaboration and hosting

### Start a local team workspace

```bash
bash Start-Team.command
```

1. Open [http://127.0.0.1:4310](http://127.0.0.1:4310) or the address printed by the server.
2. Register with the private registration code printed at startup or supplied by the host. Use a unique password of at least 12 characters.
3. Create a workspace, then invite registered users by username.
4. Assign editor or viewer permissions through Team.
5. Open the shared canvas to work with others on the same host.

| Role | Access |
| --- | --- |
| Owner | Edit the project, manage members, publish shared kits and manage private releases. |
| Editor | Read and edit the shared canvas. |
| Viewer | Read the canvas without writing changes. |

Shared kits are available within the server's marketplace. Only publish assets that you have permission to redistribute.

### Configuration

For a customized host, copy the environment template if you do not already have a local configuration.

```bash
cp -n server/.env.example server/.env
```

| Environment variable | Purpose |
| --- | --- |
| `PORT` | Local listener port, default 4310. |
| `SK_CANVAS_ZK_STUDIOS_ORIGIN` | Exact public HTTPS origin for remote hosting. |
| `SK_CANVAS_ZK_STUDIOS_DATA_FILE` | Dedicated JSON database path. The example uses a private directory. |
| `SK_CANVAS_ZK_STUDIOS_REGISTRATION_CODE` | Optional private registration code. |
| `SK_CANVAS_ZK_STUDIOS_REGISTRATION_FILE` | Alternative file-based registration code. Use one source only. |
| `SK_CANVAS_ZK_STUDIOS_TLS_KEY`, `SK_CANVAS_ZK_STUDIOS_TLS_CERT` | Optional TLS key and certificate file paths. |

After changing the configuration, restart the server. Remote clients require HTTPS. Use a trusted TLS configuration or a same-host reverse proxy that preserves Host and Origin. Browser clients should load the full Studio from the same origin as the team API. Static GitHub Pages hosting can serve a web build but cannot execute the Node.js team backend.

The service includes password hashing with scrypt, session expiration, authentication rate limits, role checks, request validation and local file permissions. Store secrets outside Git, protect the database and back up both projects and server data. The host can read its workspace database. The service has not received an independent security audit and should be reviewed before a public production deployment.

## Development and contributions

### Prepare a development environment

```bash
git pull --ff-only origin main
git switch -c feature/my-improvement

bash prepare.sh web
(cd studio && flutter run -d chrome)
```

Create a new branch name for each change. Work in the source directories below and avoid modifying generated build output.

| Change | Edit |
| --- | --- |
| Add a component type or change the project schema | `packages/sk_canvas_zk_studios/lib/src/project.dart`, renderer, editor palette, validation tests and compatible server validation. |
| Change appearance or rendering | `packages/sk_canvas_zk_studios/lib/src/canvas.dart` and synchronize its text asset. |
| Change drag and resize behavior | `packages/sk_canvas_zk_studios/lib/src/editor.dart` |
| Add a template | `packages/sk_canvas_zk_studios/lib/src/samples.dart` and its sample tests. |
| Improve color or code preview controls | `packages/sk_canvas_zk_studios/lib/src/studio_controls.dart` |
| Improve generated source | `packages/sk_canvas_zk_studios/lib/src/source_export.dart` and export tests. |
| Improve compact builder UI | `packages/sk_canvas_zk_studios/example/lib/compact.dart` |
| Improve full Studio UI or collaboration | `studio/lib/` |
| Improve backend or framework adapters | `server/` and `server/test.js` |

### Validate changes before committing

If you edit the renderer, format and copy the canonical file into the source asset. The package release check verifies the two files match.

```bash
dart format packages/sk_canvas_zk_studios/lib/src/canvas.dart
cp packages/sk_canvas_zk_studios/lib/src/canvas.dart \
   packages/sk_canvas_zk_studios/lib/src/canvas_source.txt

node server/test.js
bash publish.sh check

cd studio
flutter test
flutter build web --debug
cd ..
```

Add a regression test for every bug fix or new behavior. When changing layout or export logic, test a template, a custom canvas, and the generated source. Avoid hard-coded machine paths, production credentials and personal data in shared examples.

Commit reviewed changes and open a pull request.

```bash
git status --short
git diff --check
git add .
git commit -m "Describe the completed improvement"
git push -u origin feature/my-improvement
```

GitHub Actions runs the server suite, Flutter checks and tests, compiles Studio Web and uploads the compiled web artifact. The workflow attempts SDK release validation. Publication and hosting remain separate manual operations.

## Release history

| Version | Changes |
| --- | --- |
| 0.1.0 | Reusable canvas project model, Flutter renderer, editor, seven layer types, eleven shapes, callbacks and embedded assets. |
| 0.2.0 | Terminal builder, screen presets, custom sizes, visual color selection, canvas backgrounds and Flutter/Dart/JSON preview, copy and download. |
| 0.3.0 | Five permanent sample screens, visual template previews, fresh editable copies and regression tests. |
| 0.3.1 | Fixed unresolved imports in generated asset copies by bundling the renderer as a text asset, excluded generated directories from analysis and added renderer synchronization validation. |

Version **0.4.0** bundles the full Studio client and assets in the SDK example. Run `bash Start-Builder.command --compact chrome` for the compact editor. Keep the files in `example/lib/full/` and `example/assets/` synchronized with the equivalent Studio sources before publishing.

See the [SDK changelog](packages/sk_canvas_zk_studios/CHANGELOG.md) for the versioned package changes.

## Publish an update

Use a new package version for each public release. Update the SDK's `pubspec.yaml` and `CHANGELOG.md`. Update the Studio version as appropriate when changing the app itself.

From the repository root:

```bash
bash publish.sh check
bash publish.sh publish
```

The second command repeats validation, prompts for Google authentication and requests confirmation before publishing the reusable SDK and its example. The package includes the full Studio client. The backend is separate. Review all proposed files, warnings and version hints before confirming publication.

After merging changes to the GitHub main branch, optionally create a version tag and a GitHub Release for the tested version. Attach generated APKs to Releases when appropriate. The APKs should remain outside ordinary source commits.

See [PUBLISHING.md](packages/sk_canvas_zk_studios/PUBLISHING.md) for the detailed package release procedure.

## Verification and limitations

The [verification record](VERIFY.md) describes results obtained during local development of v0.3.1 and earlier releases.

| Verification | Last recorded result |
| --- | --- |
| Flutter SDK tests | 8 passed |
| Compact builder tests | 3 passed |
| Full Studio tests | 4 passed |
| Node.js server regression suite | Passed using in-memory request handling |
| Full Studio web compilation | Passed |
| Standalone generated Flutter bundle | Passed |
| v0.3.1 pub.dev dry run | Completed with an advisory repository URL warning |
| Android APK | Earlier v0.2.0 debug builds and signatures verified. Newer versions require fresh builds. |
| Live Chrome file downloads, native file dialogs and physical devices | Manual verification pending |
| Independent security audit | Pending |

Additional limitations include compatibility notices for deprecated Material imports on newer Flutter SDKs, host-specific font and file-picker behavior, no legacy v1 project migration, and no standalone style-only kit support. Imported layers can overlap because their original placement is retained. Use trusted assets and hold backups of existing projects before importing or overwriting them.

For build issues, verify `flutter doctor -v`. If the IDE reports errors from outdated generated files, clean and rebuild the app:

```bash
(cd studio && flutter clean && flutter pub get)
bash Start-Web.command
```

## License

The reusable Flutter SDK and its bundled example are available under the [MIT license](packages/sk_canvas_zk_studios/LICENSE). The full Studio client is included under MIT. The server is outside that license. See the [repository license scope](LICENSE).

Maintained by **Subramanian K** · [GitHub profile](https://github.com/subramanian-sk22).
