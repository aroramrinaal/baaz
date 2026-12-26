#!/usr/bin/env bash
# Build Baaz with the Swift compiler alone, into .build/release/Baaz (where bundle.sh looks).
# `swift build -c release` gives the same binary, but needs SwiftPM, which the Command Line Tools
# without Xcode may not have.

set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/release
swiftc -O -swift-version 5 -target arm64-apple-macosx26.0 -module-name Baaz $(find Sources/Baaz -name "*.swift") -o .build/release/Baaz
echo "built .build/release/Baaz"
