#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/packages/sk_canvas_zk_studios"
export PATH="$HOME/Develop/flutter/bin:$HOME/development/flutter/bin:$HOME/flutter/bin:$PATH"
mode="${1:-check}"
case "$mode" in
  check|publish) ;;
  *) echo "Usage: bash publish.sh [check|publish]" >&2; exit 2 ;;
esac
if [[ $# -gt 1 ]]; then echo 'Unexpected argument.' >&2; exit 2; fi
grep -qx 'name: sk_canvas_zk_studios' pubspec.yaml
grep -qx 'MIT License' LICENSE
version=$(awk '/^version: / {print $2}' pubspec.yaml)
[[ -n "$version" ]]
export PUB_HOSTED_URL=https://pub.dev
echo "Checking sk_canvas_zk_studios $version"
bash check-package.sh
if [[ "$mode" == check ]]; then
  echo "Dry run complete. Nothing was uploaded."
  exit 0
fi
echo "Review the file list above. The SDK and example will be public."
dart pub login
dart pub publish
echo "Check https://pub.dev/packages/sk_canvas_zk_studios/versions/$version"
