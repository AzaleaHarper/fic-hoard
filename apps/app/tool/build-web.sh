#!/usr/bin/env bash
# Builds the app for the browser, whole: the app, and every font it may need, so that the
# server serves all of it and a page of the app asks nobody else for anything.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --no-web-resources-cdn "$@"
node tool/web-fonts.ts
