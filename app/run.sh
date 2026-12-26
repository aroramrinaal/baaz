#!/usr/bin/env bash
# Build Baaz.app and open it. Baaz finds SARVAM_API_KEY by itself, here or in .zshrc.
# It is opened as an app, not run as a command, so that macOS asks about Baaz and not about the terminal.

set -euo pipefail
cd "$(dirname "$0")"
./build.sh
./bundle.sh
pkill -x Baaz && sleep 1 || true
# What it does goes to ~/Library/Logs/Baaz.log, without what it types.
open Baaz.app --args --log "$@"
