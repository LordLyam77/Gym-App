#!/usr/bin/env bash
# Netlify build: install the pinned Flutter SDK, then build the web app.
# Flutter is kept in Netlify's build cache folder when it survives between
# deploys; otherwise a fresh shallow clone is made (adds ~1-2 min).
set -euo pipefail

FLUTTER_VERSION="3.50.2"
CACHE_ROOT="${NETLIFY_BUILD_CACHE:-/opt/build/cache}"
mkdir -p "$CACHE_ROOT" 2>/dev/null || CACHE_ROOT="$HOME"
FLUTTER_DIR="$CACHE_ROOT/flutter-$FLUTTER_VERSION"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo "Installing Flutter $FLUTTER_VERSION"
  rm -rf "$FLUTTER_DIR"
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
flutter build web --release --no-web-resources-cdn
