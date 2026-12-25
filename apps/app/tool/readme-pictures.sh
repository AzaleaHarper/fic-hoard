#!/bin/bash
# The pictures the README shows (docs/pictures/): screens of the app as it is today, on a phone,
# in light, drawn by the test that draws every screen (test/pictures_test.dart) with the tests'
# own made-up fics.
#
#   bash apps/app/tool/readme-pictures.sh           draws them and puts them into docs/pictures:
#                                                   look at them, then commit them
#   bash apps/app/tool/readme-pictures.sh --check   draws them and fails if docs/pictures holds
#                                                   anything else (tool/check.sh runs this)
#
# A screen that changes changes its picture, and the check fails until the new one is taken: the
# README never shows a screen the app no longer has. The README says in words what each picture
# shows, for a reader who cannot see it: read those words again when a picture changes.
set -euo pipefail
cd "$(dirname "$0")/.."

# The screens shown, by the names test/helpers/screens.dart gives them.
screens=('the hoard' 'the reader view' 'discover, what is suggested')
kept=../../docs/pictures
drawn=build/screens/phone-light

# A screen's picture is named as the test names it: the screen's name in small letters, with a
# dash for whatever is no letter and no digit.
file() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g'; }

names=$(printf '%s|' "${screens[@]}")
for screen in "${screens[@]}"; do rm -f "$drawn/$(file "$screen").png"; done
# In UTC, as GitHub's machines are: a date on a screen is the same wherever this runs.
TZ=UTC flutter test test/pictures_test.dart --name "^(${names%|}) \\(light, phone\\)\$"

status=0
for screen in "${screens[@]}"; do
  name="$(file "$screen").png"
  if [ ! -s "$drawn/$name" ]; then
    echo "No picture of \"$screen\" was drawn: is it still a screen in test/helpers/screens.dart?"
    exit 1
  fi
  if [ "${1:-}" = --check ]; then
    cmp -s "$drawn/$name" "$kept/$name" || { echo "docs/pictures/$name is not \"$screen\" as the app draws it now."; status=1; }
  else
    mkdir -p "$kept"
    cp "$drawn/$name" "$kept/$name"
    echo "docs/pictures/$name"
  fi
done
# A picture there of a screen that is not in the list above would never be looked at again.
for path in "$kept"/*.png; do
  [ -e "$path" ] || continue
  known=0
  for screen in "${screens[@]}"; do
    if [ "$(basename "$path")" = "$(file "$screen").png" ]; then known=1; fi
  done
  [ "$known" = 1 ] || { echo "docs/pictures/$(basename "$path") is of no screen named in apps/app/tool/readme-pictures.sh."; status=1; }
done
if [ "$status" != 0 ]; then
  echo "To take the pictures as the app draws them now: bash apps/app/tool/readme-pictures.sh"
  echo "(then look at them, and at what the README says of each, before they are committed)."
fi
exit "$status"
