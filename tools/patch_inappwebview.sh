#!/usr/bin/env bash
#
# Workaround for flutter_inappwebview_android 1.1.3 (the latest stable line).
#
# Its android/build.gradle references the legacy 'proguard-android.txt', which
# Android Gradle Plugin 8.7+ rejects with:
#   getDefaultProguardFile('proguard-android.txt') is no longer supported
# The offending line was only fixed on the 6.2.0 beta channel, so rewrite it to
# the supported 'proguard-android-optimize.txt' in the pub cache before the
# Android build. Safe to run repeatedly.
#
#   bash tools/patch_inappwebview.sh
#
# Requires 'flutter pub get' to have run first (so the package is in the cache).
set -euo pipefail

shopt -s nullglob
patched=0

for file in "$HOME"/.pub-cache/hosted/pub.dev/flutter_inappwebview_android-*/android/build.gradle; do
  if grep -q "proguard-android.txt" "$file"; then
    sed -i 's/proguard-android\.txt/proguard-android-optimize.txt/g' "$file"
    echo "==> Patched $file"
    patched=1
  fi
done

if [ "$patched" -eq 0 ]; then
  echo "==> No patch needed (flutter_inappwebview already compatible)."
fi
