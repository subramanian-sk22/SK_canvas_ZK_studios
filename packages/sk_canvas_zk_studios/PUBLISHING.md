# Publishing the SDK

From the project root, run `bash publish.sh check` for validation or `bash publish.sh publish` to validate, sign in and start interactive publication.

Only this package directory belongs on pub.dev. It is MIT licensed. Check the author attribution, package name availability and rights to redistribute the files before release. Version 0.4.0 includes the full Studio client, compact editor, SDK and CLI. Review all three before releasing. No hosted release is claimed.

1. Install Flutter stable. Run bash check-package.sh in this directory. This resolves dependencies, checks Dart formatting, analyzes the library, runs the tests and validates a publication dry run. Check the entire file list and address warnings. Add your actual public repository URL to pubspec.yaml when available.
2. Sign in to the Google account that should own the package using dart pub login. Never put the credentials in this repository.
3. Run dart pub publish here. Read the package summary and confirm only the intended version. Do not publish from the Studio directory. Published package versions are normally permanent.
4. Verify the listing on pub.dev and test flutter pub add sk_canvas_zk_studios in a clean application. If the name is unavailable, change the package name, all package imports including the generated Dart source, and the dependency in Studio and the example before rechecking.
5. To use a verified publisher, follow pub.dev's publisher process. The GitHub workflow does not upload to pub.dev.

Official instructions: https://dart.dev/tools/pub/publishing
