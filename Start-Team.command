#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/Develop/flutter/bin:$HOME/development/flutter/bin:$HOME/flutter/bin:$PATH"
bash prepare.sh web
(cd studio && flutter build web --release)
exec node server/server.js
