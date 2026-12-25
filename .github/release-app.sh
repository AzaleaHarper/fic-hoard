#!/usr/bin/env bash
# Attaches the signed Android app to the release: every one of its files (one for each kind of
# processor; apps/app/tool/sign-apks.sh names them), or none.
#
#   bash .github/release-app.sh X.Y.Z dir     dir holds the signed files
#
# None is what a fork has, with no signing key: it releases only the browser script. On this
# repository a missing file is a fault, and so is a part of the app anywhere: phones of one kind
# would be left behind without a word.
#
# Uses GITHUB_REF_NAME (the tag), GITHUB_REPOSITORY, and `gh` with GH_TOKEN.
set -euo pipefail
VERSION="${1:?the version, as X.Y.Z}"
DIR="${2:?where the signed files are}"
HERE="$(cd "$(dirname "$0")" && pwd)"

files=()
missing=()
while read -r name; do
  if [ -f "$DIR/$name" ]; then files+=("$DIR/$name"); else missing+=("$name"); fi
done < <(bash "$HERE/../apps/app/tool/sign-apks.sh" --names "$VERSION")

if [ "${#missing[@]}" -eq 0 ]; then
  gh release upload "${GITHUB_REF_NAME:?}" "${files[@]}" --clobber
elif [ "${GITHUB_REPOSITORY:?}" = AzaleaHarper/fic-hoard ] || [ "${#files[@]}" -gt 0 ]; then
  echo "no signed app to attach: ${missing[*]}"
  exit 1
else
  echo "no signed app: only the browser script is released"
fi
