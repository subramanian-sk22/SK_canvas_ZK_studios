#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/Develop/flutter/bin:$HOME/development/flutter/bin:$HOME/flutter/bin:$PATH"
target="${1:-web}"
case "$target" in macos|web|android) ;; *) echo "Use web, macos or android"; exit 2;; esac
command -v flutter >/dev/null || { echo 'Flutter SDK missing. Add flutter/bin to PATH and run flutter doctor.'; exit 2; }
root="$PWD"
if [[ ! -d "studio/$target" ]]; then
 temp="$(mktemp -d)"
 trap 'rm -rf "$temp"' EXIT
 flutter create --no-pub --platforms="$target" --project-name=sk_canvas_zk_studios_app "$temp/sk_canvas_zk_studios_app"
 cp -R "$temp/sk_canvas_zk_studios_app/$target" studio/
fi
python3 - "$target" <<'PY'
import pathlib,plistlib,sys
for rel in ['web/index.html','web/manifest.json','android/app/src/main/AndroidManifest.xml','macos/Runner/Configs/AppInfo.xcconfig']:
 f=pathlib.Path('studio')/rel
 if f.is_file():
  s=f.read_text()
  if rel.endswith('xcconfig'): s=s.replace('PRODUCT_NAME = sk_canvas_zk_studios_app','PRODUCT_NAME = SK_canvas_ZK_studios')
  elif rel.startswith('android'): s=s.replace('android:label="sk_canvas_zk_studios_app"', 'android:label="SK_canvas_ZK_studios"')
  else:s=s.replace('sk_canvas_zk_studios_app','SK_canvas_ZK_studios')
  f.write_text(s)
if sys.argv[1]=='macos':
 for file in pathlib.Path('studio/macos/Runner').glob('*.entitlements'):
  props=plistlib.loads(file.read_bytes())
  props['com.apple.security.network.client']=True
  props['com.apple.security.files.user-selected.read-write']=True
  props.pop('com.apple.security.files.user-selected.read-only',None)
  file.write_bytes(plistlib.dumps(props))
if sys.argv[1]=='android':
 gradle=pathlib.Path('studio/android/build.gradle.kts')
 if gradle.exists():
  (gradle.parent/'sdk.gradle').write_bytes(pathlib.Path('packages/sk_canvas_zk_studios/example/sdk.gradle').read_bytes())
  if 'apply(from = "sdk.gradle")' not in gradle.read_text():
   gradle.write_text('apply(from = "sdk.gradle")\n'+gradle.read_text())

 f=pathlib.Path('studio/android/app/src/main/AndroidManifest.xml')
 s=f.read_text()
 if 'android.permission.INTERNET' not in s:
  f.write_text(s.replace('<application','<uses-permission android:name="android.permission.INTERNET"/>\n    <application',1))
PY
(cd "$root/packages/sk_canvas_zk_studios"; flutter pub get)
cd "$root/studio"
flutter pub get
