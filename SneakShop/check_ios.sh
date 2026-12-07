#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != "Darwin" ]]; then
  echo 'iOS verification requires macOS with Xcode.'
  exit 1
fi
export BYPASS_PERMISSION_LOCATION_ALWAYS=1
flutter pub get
flutter analyze
flutter test
flutter build ios --simulator
