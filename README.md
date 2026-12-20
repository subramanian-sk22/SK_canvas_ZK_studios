# SK_canvas_ZK_studios
SK_canvas_ZK_studios is a visual Flutter development framework featuring drag-and-drop UI design, customizable components, color pickers, reusable templates, team collaboration, and automatic Dart and Flutter code generation for cross-platform applications.

**Studio is the editor. The sk_canvas_zk_studios library is the reusable SDK.** This project renders the editor directly in Flutter. It does not embed the older HTML application. The optional Node service supplies network operations, HTML releases and additional source adapters.

## Open the visual builder

The launcher includes five built-in sample screens with thumbnails. Choose a sample or start with a blank canvas. Templates always open as independent copies.

Double-click Start-Builder.command on macOS, or run `bash Start-Builder.command`. Choose Chrome, a connected Flutter device, or an Android test APK. Run from a terminal with Flutter on PATH. Android builds need the Android SDK (API 36 or newer) and Gradle. iOS requires Xcode and a configured signing team.

The compact builder is included with SDK 0.3.0. Use the full Studio below for teams, asset imports and saved drafts. New screen sizes use logical pixels. Drag a component onto the canvas or tap it to insert it. Drag the corners to resize. Tap a swatch, adjust hue, saturation and brightness, then press Apply. Use Code to copy or save Flutter, a Dart model or JSON. Save JSON before closing the compact builder. Its session is temporary.

For a web build, run `bash Start-Builder.command web` and serve the resulting folder at the root of a web host. No publishing is performed.

## Quick start on macOS

Install Flutter stable and run `flutter doctor -v`. Use a directory where your user can write files. The launchers create missing platform scaffolding with flutter create, keep the checked-in Dart source and add the necessary macOS entitlements or Android internet permission. They require Python 3. Scripts do not overwrite existing platform folders. Use a fresh checkout for a new Flutter template.

| Goal | From this folder |
|---|---|
| Open native Studio with Xcode installed | Double-click Start-Studio.command or run bash Start-Studio.command |
| Local web editor in Chrome | bash Start-Web.command |
| Full web editor with same-origin team API | bash Start-Team.command |
| Android testing APK | bash prepare.sh android && (cd studio && flutter build apk --debug) |
| Server regression checks | node server/test.js |
| SDK tests and release validation | bash packages/sk_canvas_zk_studios/check-package.sh |

The APK target is studio/build/app/outputs/flutter-apk/app-debug.apk. Android needs a configured Android SDK. Team hosting requires Node 22 or newer. The Flutter SDK, generated runners, signing identities and binaries are not included.

## Edit a design

Open the default study design. Drag a layer or any of its eight handles. Use the right panel for X, Y, dimensions, font, color, shape and feedback. Press Enter or Done after a typed change. On narrow screens use the insert and settings icons to open the side drawers. Scroll the upper toolbar to access more tools. Preview runs the buttons and editable fields. Local drafts use browser or device preferences. Use the save icon for a portable copy and keep backups of large projects.

Open supports SK_canvas_ZK_studios v3 JSON, .bcomponent and component-based .bkit files. Kits includes themes, copy/paste style and a sample. Imported kit layers use their original positions and may overlap. Standalone style-only kits, v1 migration and some earlier browser-specific shortcuts are not implemented. Fonts & icons accepts fonts, PNG, standalone SVG and the first 100 simple Iconify JSON entries. SVG data is rendered into PNG. Use trusted artwork and portable TTF or OTF fonts. Browser and mobile file picker behavior varies.

## Export a canvas

Save JSON keeps a project you can open again. Browser saves use downloads. Native apps use the system file dialog.

- **Export → Flutter · main.dart** includes the model and renderer in one file. It uses the Flutter SDK and needs no Studio server. The canvas scales as a unit to fit the screen. Buttons show their messages and fields accept input. Add app-specific navigation, storage and business logic in Dart.
- **Export → Dart model · canvas_model.dart** saves only the editable canvasModel map for use in Dart. It does not launch an app.
- **Copy Flutter source** copies the same self-contained Flutter app. Only export assets you have permission to redistribute.
- HTML, React and Vue require a signed-in team connection and send the project to that host.

From this folder, create a fresh project and run on a Mac with Xcode installed.

```bash
bash create-app.sh "$HOME/Downloads/main.dart" "$HOME/Desktop/my_canvas_app"
cd "$HOME/Desktop/my_canvas_app"
flutter run -d macos
```

Use a new destination each time. Running bash create-app.sh without arguments uses the 12-layer Study room example and creates ~/Desktop/study_room_app. Use flutter devices to choose a different configured device. Build Windows on Windows, Linux on Linux and Apple targets on macOS.

For scripted conversion after running prepare.sh web, use the following command from this folder.

```bash
(cd studio && dart tool/export.dart ../examples/study_room/canvas.json ../generated)
```

## Team setup

Run Start-Team.command and use the address printed in Terminal. The default server is http://127.0.0.1:4310. Register with the private startup code. Create a workspace and add registered users by username. Members can open the shared canvas from Team. Cursor positions and revisions are polled. Disjoint layer changes can merge. Conflicting changes pause sync. Download a local backup before reloading the remote copy. The marketplace is shared among this server's workspaces. Only publish assets that you can redistribute. The owner can deploy a private HTML representation and restore one of five releases. Native app sessions and browser sessions are separate.

The desktop app can use the running server. For browsers use the web build served by Node on the same origin. Flutter's separate development server and GitHub Pages do not supply a team API. Use a trusted HTTPS host for remote devices, including Android. The host can set SK_CANVAS_ZK_STUDIOS_ORIGIN and provide SK_CANVAS_ZK_STUDIOS_TLS_KEY and SK_CANVAS_ZK_STUDIOS_TLS_CERT file paths or use a same-host TLS reverse proxy preserving Host and Origin. Copy server/.env.example to server/.env to customize settings. Never commit keys or server data. Local drafts and installed kits are stored per device profile. Use separate profiles on shared systems. The service stores a host-readable JSON database. It has not been independently audited.

## SDK and verification

The MIT license is limited to packages/sk_canvas_zk_studios. Use a path dependency while the package is unpublished. See packages/sk_canvas_zk_studios/PUBLISHING.md for the publishing steps. No credentials are bundled. The CI workflow builds Studio Web, runs Flutter tests and attempts a package dry run. It does not publish or deploy automatically. Read VERIFY.md for the actual local verification status.
