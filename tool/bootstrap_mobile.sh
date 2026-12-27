#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Generate the SDK's standard native host wrappers in an isolated temp directory.
# Existing wrappers are not overwritten. The checked-in adapters are installed
# only into newly generated wrappers.
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
flutter create --project-name fieldnote --org dev.fieldnote.demo --platforms=android,ios --no-pub "$TMP/fieldnote"
if [ ! -d android ]; then
  cp -R "$TMP/fieldnote/android" android
  cp platform/android/MainActivity.kt android/app/src/main/kotlin/dev/fieldnote/demo/fieldnote/MainActivity.kt
fi
if [ ! -d ios ]; then
  cp -R "$TMP/fieldnote/ios" ios
  cp platform/ios/AppDelegate.swift ios/Runner/AppDelegate.swift
fi
