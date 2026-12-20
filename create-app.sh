#!/bin/bash
# Create a fresh Flutter project without changing the supplied source.
set -euo pipefail
export PATH="$HOME/Develop/flutter/bin:$HOME/development/flutter/bin:$HOME/flutter/bin:$PATH"
root="$(cd "$(dirname "$0")" && pwd)"
src="${1:-$root/examples/study_room/lib/main.dart}"
out="${2:-$HOME/Desktop/study_room_app}"
if [[ ! -f "$src" ]]; then echo "Missing Flutter source file: $src" >&2; exit 1; fi
if [[ -e "$out" || -L "$out" ]]; then echo "Choose a new output folder. Already exists: $out" >&2; exit 1; fi
if ! grep -Eq 'void main\(' "$src"; then echo 'Select the Flutter main.dart export.' >&2; exit 1; fi
flutter create --empty --no-pub --project-name=canvas_app --platforms=android,ios,macos,windows,linux,web "$out"
cp "$src" "$out/lib/main.dart"
cd "$out"
flutter pub get --offline || flutter pub get
printf 'Project ready. Run the following commands on macOS.\ncd %q\nflutter run -d macos\n' "$PWD"
