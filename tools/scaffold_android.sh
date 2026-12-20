#!/usr/bin/env bash
#
# Generates the Android platform folder that is intentionally NOT committed to
# this repository (see .gitignore) and then overlays the small set of native
# tweaks the browser needs. Run this locally and in CI before building.
#
#   bash tools/scaffold_android.sh
#
# Requires the Flutter SDK (and a JDK) to be on PATH.
set -euo pipefail

# ---------------------------------------------------------------------------
# Change these before publishing your own build.
# ---------------------------------------------------------------------------
ORG="com.traebrowser"
PROJECT_NAME="trae_browser"

# Move to the repository root (the folder that contains pubspec.yaml).
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# NOTE: deliberately no --overwrite. Without it, 'flutter create' only creates
# the missing android/ folder and leaves our lib/, pubspec.yaml and README.md
# untouched.
echo "==> Generating the Android platform folder with 'flutter create'"
flutter create \
  --platforms=android \
  --org "$ORG" \
  --project-name "$PROJECT_NAME" \
  .

echo "==> Applying native overlay (manifest + network security config)"
OVERLAY_DIR="$ROOT_DIR/tools/android_overlay"
if [ -d "$OVERLAY_DIR" ]; then
  cp -R "$OVERLAY_DIR"/. "$ROOT_DIR"/
else
  echo "!! Overlay directory not found: $OVERLAY_DIR" >&2
  exit 1
fi

echo "==> Done. Android project is ready under ./android"
