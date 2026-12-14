#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
build="${BUILD_DIR:-$PWD/build}"
mkdir -p "$build"
xcrun swiftc -module-cache-path "$build/modules" -swift-version 5 \
    Sources/{BoardCheck,History,Engine,Preview}.swift Tests/main.swift -o "$build/check-cycle"
"$build/check-cycle" "$@"
