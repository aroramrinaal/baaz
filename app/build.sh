#!/usr/bin/env bash
# Build Baaz with the Swift compiler alone, into .build/release/Baaz (where bundle.sh looks).
# "swift build -c release" gives the same binary, but needs a working SwiftPM, which the
# Command Line Tools without Xcode do not always have.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/release
swiftc -O -swift-version 5 -target arm64-apple-macosx26.0 -module-name Baaz Sources/Baaz/*.swift -o .build/release/Baaz
echo "built .build/release/Baaz"
