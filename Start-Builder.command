#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
export PATH="$HOME/Develop/flutter/bin:$HOME/development/flutter/bin:$HOME/flutter/bin:$PATH"
cd "$root/packages/sk_canvas_zk_studios"
flutter pub get --offline || flutter pub get
cd "$root"
exec dart --packages=packages/sk_canvas_zk_studios/.dart_tool/package_config.json packages/sk_canvas_zk_studios/bin/studio.dart "$@"
