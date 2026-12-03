#!/usr/bin/env bash
# Builds the Android preview APK on EAS, waits for it, then publishes it to the landing release.
set -euo pipefail
ID=$(npx --yes eas-cli@latest build -p android --profile preview --non-interactive --wait --json | node -e 'const b=JSON.parse(require("fs").readFileSync(0,"utf8"));console.log((Array.isArray(b)?b[0]:b).id)')
"$(dirname "$0")/publish-apk.sh" "$ID"
