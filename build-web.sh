#!/usr/bin/env bash
# Vercel build: install the pinned Flutter SDK, then build the web app.
# Vercel has no Flutter, so a shallow clone is made on each deploy (~1-2 min).
set -euo pipefail

FLUTTER_VERSION="3.50.2"
FLUTTER_DIR="$HOME/flutter-$FLUTTER_VERSION"

# Flutter's installer needs unzip; Vercel's build image may not ship it.
if ! command -v unzip >/dev/null 2>&1; then
  echo "Installing unzip"
  dnf install -y unzip >/dev/null 2>&1 || yum install -y unzip >/dev/null 2>&1
fi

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
