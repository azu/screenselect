#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/screenselect.XXXXXXXX")
swiftc -swift-version 6 -O -D DEMO -module-cache-path "${TMPDIR:-/tmp}/screenselect-modules" Sources/*.swift Demo/*.swift -o "$tmp/frames"
"$tmp/frames" "${2:-}" | ffmpeg -loglevel error -f rawvideo -pix_fmt rgba -s 1440x900 -r 30 -i - -c:v libx264 -preset fast -pix_fmt yuv420p -movflags +faststart -n "$1"
