#!/usr/bin/env bash
# Usage: scripts/publish-apk.sh [build-id]
# Downloads the latest finished EAS Android preview APK (or the given build) and
# replaces keymachinesales.apk on the landing repo's v1.0.0 release.
set -euo pipefail

REPO=OrbenyxTech/keymachinesales-landing-page
TAG=v1.0.0
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ -n "${1:-}" ]; then
  JSON=$(npx --yes eas-cli@latest build:view "$1" --json)
  URL=$(printf '%s' "$JSON" | node -e 'const b=JSON.parse(require("fs").readFileSync(0,"utf8"));if(b.status!=="FINISHED")process.exit(2);console.log(b.artifacts.applicationArchiveUrl)')
else
  JSON=$(npx --yes eas-cli@latest build:list --platform android --build-profile preview --status finished --limit 1 --non-interactive --json)
  URL=$(printf '%s' "$JSON" | node -e 'const b=JSON.parse(require("fs").readFileSync(0,"utf8"))[0];console.log(b.artifacts.applicationArchiveUrl)')
fi

echo "Downloading $URL"
curl -fL -o "$TMP/keymachinesales.apk" "$URL"
ls -lh "$TMP/keymachinesales.apk"
gh release upload "$TAG" "$TMP/keymachinesales.apk" -R "$REPO" --clobber
echo "Done: https://github.com/$REPO/releases/download/$TAG/keymachinesales.apk"
