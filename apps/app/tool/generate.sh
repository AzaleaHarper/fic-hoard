#!/bin/bash
# Regenerates what is generated: the freezed / json code beside the models, the translations, and
# the script the reader runs in a fic site's page (built from packages/content; needs Node).
cd "$(dirname "$0")/.." || exit 1
node ../../packages/content/build.mjs && flutter gen-l10n && dart run build_runner build
