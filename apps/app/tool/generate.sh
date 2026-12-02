#!/bin/bash
# Regenerates what is generated: the freezed / json code beside the models, and the translations.
cd "$(dirname "$0")/.." || exit 1
flutter gen-l10n && dart run build_runner build
