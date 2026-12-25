#!/usr/bin/env bash
# The Android app is released as one file for each kind of processor a phone can have, so that
# a phone downloads only the code it can run. This signs them all with the project's key
# (tool/sign-apk.sh, which hands back nothing that is not signed with exactly that key) and
# then looks into each signed file: it holds the code of its own kind of processor and of no
# other, and it is the version the release names, with the build number that version gives.
#
#   bash tool/sign-apks.sh built-dir signed-dir X.Y.Z   signs built-dir/app-<kind>-release.apk
#                                                       into signed-dir/fic-hoard-X.Y.Z-<kind>.apk
#   bash tool/sign-apks.sh --names X.Y.Z                only says what the signed files are called
#
# The kinds are the ones `flutter build apk --release --split-per-abi` builds for. One that was
# not built is a fault, and so is one that was built and is not known here: a release leaves no
# phone behind without a word, and publishes no file that nobody checked. The signed files are
# handed back all together, when every one of them is right, or not at all.
#
# Phones compare the build number, and take a file only when its number is not lower than the
# installed one's. Left to itself a build split by processor adds a thousand or more to it,
# another amount for each kind; the app is built with `-P force-version-code-ignoring-abi=true`,
# and a file with any other number than the version's own is refused here.
#
# The environment is tool/sign-apk.sh's.
set -euo pipefail
KINDS=(armeabi-v7a arm64-v8a x86_64)

if [ "${1:-}" = --names ]; then
  for kind in "${KINDS[@]}"; do echo "fic-hoard-${2:?the version, as X.Y.Z}-$kind.apk"; done
  exit 0
fi

BUILT="${1:?where the app was built}"
SIGNED="${2:?where to put the signed files}"
VERSION="${3:?the version, as X.Y.Z}"
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$(ls -d "${ANDROID_HOME:?}"/build-tools/* | sort -V | tail -1)"

[[ "$VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || { echo "not a version: $VERSION"; exit 1; }
BUILD=$((10#${BASH_REMATCH[1]} * 10000 + 10#${BASH_REMATCH[2]} * 100 + 10#${BASH_REMATCH[3]}))

for kind in "${KINDS[@]}"; do
  [ -f "$BUILT/app-$kind-release.apk" ] || { echo "the app was not built for $kind: there is no $BUILT/app-$kind-release.apk"; exit 1; }
done
for built in "$BUILT"/app-*-release.apk; do
  kind="${built##*/app-}"
  kind="${kind%-release.apk}"
  [[ " ${KINDS[*]} " == *" $kind "* ]] || { echo "the app was built for a kind of processor that is not known here: ${built##*/}"; exit 1; }
done

# All of them or none: the files are handed back only when every one of them is right.
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
for kind in "${KINDS[@]}"; do
  name="fic-hoard-$VERSION-$kind.apk"
  bash "$HERE/sign-apk.sh" "$BUILT/app-$kind-release.apk" "$WORK/$name"
  # What the signed file says of itself, as a phone reads it.
  said="$("$TOOLS/aapt2" dump badging "$WORK/$name")"
  holds="$(sed -n 's/^native-code: //p' <<<"$said")"
  is="$(sed -n "s/^package: .* versionName='\([^']*\)'.*/\1/p" <<<"$said")"
  number="$(sed -n "s/^package: .* versionCode='\([^']*\)'.*/\1/p" <<<"$said")"
  if [ "$holds" != "'$kind'" ]; then echo "$name holds the code of ${holds:-no processor}, not of $kind alone"; exit 1; fi
  if [ "$is" != "$VERSION" ]; then echo "$name is version ${is:-unknown}, not $VERSION"; exit 1; fi
  if [ "$number" != "$BUILD" ]; then echo "$name has build number ${number:-unknown}, not $BUILD"; exit 1; fi
  echo "$name: $kind, version $is, build $number, $(stat -c %s "$WORK/$name") bytes"
done
mkdir -p "$SIGNED"
for kind in "${KINDS[@]}"; do mv "$WORK/fic-hoard-$VERSION-$kind.apk" "$SIGNED/"; done
