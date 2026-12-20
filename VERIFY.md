# Verification record · Flutter source preview

The server suite exercised Node request handlers using in-memory requests. It checked account roles, session ending, workspace membership and revocation, state polling, revision conflicts, kit sharing, web export adapters and access to private releases. See server-tests.txt. No listener, real device or external account was involved.

SDK 0.3.1 local verification

- Fixed analyzer errors from a standalone copy of canvas.dart in compiled assets by bundling a synchronized canvas_source.txt instead. Root and package analyzer configurations exclude generated build directories.
- All 15 SDK, compact builder and Studio tests passed. Studio web compiled with the new text asset. The regenerated Study room standalone export compiled. SDK and Studio analysis reported informational notices only. Material imports remain for compatibility with Flutter 3.24+.
- Pub dry-run completed with the optional repository warning. The archive includes canvas_source.txt. No publication or GitHub push was performed.

SDK 0.3.0 local verification

- Eight SDK tests, three compact builder tests and four full Studio tests passed (15 total). Five sample screens were validated for layer bounds, JSON round trips, export data and independent copies. A mobile widget test opened a sample and reopened the gallery.
- SDK analysis reported only informational notices. Pub dry-run listed the expected 22 KB SDK archive, with the optional repository warning and version progression hint from 0.1.0. The release script accepts those specific advisory messages and still checks tests and requires interactive publication confirmation. No upload performed.
- Existing 0.2.0 Android builds do not include the new gallery. Generate a fresh APK with Start-Builder.command apk.

SDK 0.2.0 local verification

- Three SDK tests, four full Studio tests and two compact editor tests passed. The latter cover a 390×844 viewport and a 1260×840 viewport, adding a button, choosing a fill and copying code from all three export tabs.
- Full Studio compiled for web debug. The compact builder compiled for web release and Android debug (universal and ARM64). Both test APK signatures verified. These use Flutter template application metadata and temporary debug signing. The Android release build could not download engine artifacts.
- A standalone exported sample compiled as a Flutter Darwin debug bundle. Browser download checks used simulated browser controls. Local Chrome startup failed in the isolated build environment. Physical installations and native save dialogs remain unverified.
- No public deployment or SDK 0.2.0 upload was performed. The MIT license applies to packages/sk_canvas_zk_studios only.

Before releasing, verify platform-specific file selection, Flutter engine and dependency versions, layout at multiple window sizes, keyboard editing, drag handles, fonts, pointer positions, offline recovery and independent devices on your HTTPS host. Additional browser shortcuts and legacy v1 migration from the original editor are outside this preview.
