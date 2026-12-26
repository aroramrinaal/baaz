#!/usr/bin/env bash
# Build Baaz.app from the release binary. Set BAAZ_SIGN_IDENTITY=- for an ad hoc build.
# macOS ties Accessibility and Screen Recording to the signature. An ad hoc one changes with every build, so
# without a certificate Baaz is to be known by its identifier. That is for development only: any app could
# claim the same identifier. A build for others needs a real certificate.

set -euo pipefail
cd "$(dirname "$0")"
test -x .build/release/Baaz || { echo 'First run swift build -c release' >&2; exit 1; }
identity="${BAAZ_SIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
    identity="$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/ && !id {id=$2} END {print id}')"
fi
stage="$(mktemp -d .bundle.XXXXXXXX)"
trap 'rm -rf "$stage"' EXIT
app="$stage/Baaz.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
cp .build/release/Baaz "$app/Contents/MacOS/Baaz"
plutil -lint "$app/Contents/Info.plist"
if [[ -z "$identity" || "$identity" == "-" ]]; then
    name="$(plutil -extract CFBundleIdentifier raw Info.plist)"
    codesign --force --sign - --requirements "=designated => identifier \"$name\"" "$app"
else
    codesign --force --sign "$identity" "$app"
fi
codesign --verify --strict "$app"
rm -rf Baaz.app
mv "$app" Baaz.app
