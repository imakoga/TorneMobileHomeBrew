#!/bin/bash
# Build the Linux desktop app and package it as a tar.gz.
#
# Run this ON a Linux machine (the build host), from anywhere:
#   tool/build_linux_desktop.sh
# Output: build/TorneMobileHomeBrew-linux-<version>.tar.gz
#
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')
flutter build linux --release

STAGE="build/TorneMobileHomeBrew-linux"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -r build/linux/x64/release/bundle/. "$STAGE/"
cp linux/torne-mobile-hb.desktop "$STAGE/"

tar czf "build/TorneMobileHomeBrew-linux-${VERSION}.tar.gz" \
  -C build "TorneMobileHomeBrew-linux"
echo "built: build/TorneMobileHomeBrew-linux-${VERSION}.tar.gz"
