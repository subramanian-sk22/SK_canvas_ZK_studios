#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v flutter >/dev/null || { echo 'Flutter SDK required. Nothing was published.'; exit 2; }
if ! cmp -s lib/src/canvas.dart lib/src/canvas_source.txt; then
  echo 'Renderer text asset is stale. Run cp lib/src/canvas.dart lib/src/canvas_source.txt' >&2
  exit 1
fi
if [[ -d ../../studio/lib ]]; then
  for name in assets browser collaboration device main source_export team tools transport; do
    cmp "../../studio/lib/$name.dart" "example/lib/full/$name.dart"
  done
  for name in sample.json indigo.bkit; do
    cmp "../../studio/assets/$name" "example/assets/$name"
  done
fi
flutter pub get
dart format --output=none --set-exit-if-changed bin lib test example/lib example/test
flutter analyze --no-pub --no-fatal-infos bin lib test example/lib example/test
flutter test --no-pub
(cd example && flutter test --no-pub)
# pub returns a nonzero status even for this single optional URL warning.
report=$(mktemp)
trap 'rm -f "$report"' EXIT
if dart pub publish --dry-run >"$report" 2>&1; then
  cat "$report"
else
  result=$?
  cat "$report"
  if grep -Fq 'strongly recommended to include a "homepage" or "repository" field in your pubspec.yaml' "$report" &&
     { grep -Fxq 'Package has 1 warning.' "$report" ||
       { grep -Fxq 'Package has 1 warning and 1 hint.' "$report" &&
         grep -Fq 'It seems you are not publishing an incremental update.' "$report"; }; } &&
     ! grep -Eiq 'error|exception|failed' "$report"; then
    echo 'Optional project link missing. Review the warning and any version hint before confirming publication.'
  else
    exit "$result"
  fi
fi
