#!/usr/bin/env bash
# Signs the Android app with the project's key, and refuses to hand back anything that is not
# signed with exactly that key: by the key's own fingerprint, not by a name anyone can give a
# key. A phone takes an update only from the key its copy was signed with, so an app signed
# with any other would install nowhere the app already is.
#
#   bash tool/sign-apk.sh built.apk signed.apk
#
#   ANDROID_KEYSTORE_FILE      the keystore
#   ANDROID_KEYSTORE_PASSWORD  its password
#   ANDROID_KEY_ALIAS          the key in it
#   ANDROID_KEY_PASSWORD       that key's password
#   SIGNER                     the SHA-256 of the key's certificate, in lower-case hex
#
# The app is built without the key (whatever it is signed with then is replaced here), so that
# nothing that runs while it is built is ever near the key.
set -euo pipefail
BUILT="${1:?the app as built}"
SIGNED="${2:?where to put the signed app}"
: "${ANDROID_KEYSTORE_FILE:?}" "${ANDROID_KEYSTORE_PASSWORD:?}" "${ANDROID_KEY_ALIAS:?}" "${ANDROID_KEY_PASSWORD:?}" "${SIGNER:?}"
TOOLS="$(ls -d "${ANDROID_HOME:?}"/build-tools/* | sort -V | tail -1)"
WORK="$(mktemp -d)"

# As a phone wants it laid out (the build does this; signing must come after it, so it is checked).
"$TOOLS/zipalign" -c 4 "$BUILT"
"$TOOLS/apksigner" sign \
  --ks "$ANDROID_KEYSTORE_FILE" --ks-pass env:ANDROID_KEYSTORE_PASSWORD \
  --ks-key-alias "$ANDROID_KEY_ALIAS" --key-pass env:ANDROID_KEY_PASSWORD \
  --out "$WORK/signed.apk" "$BUILT"

"$TOOLS/apksigner" verify --print-certs "$WORK/signed.apk" > "$WORK/signer.txt"
grep -i -E 'certificate (DN|SHA-256)' "$WORK/signer.txt" || true
[ "$(grep -c 'certificate SHA-256 digest' "$WORK/signer.txt")" = 1 ] || { echo "expected exactly one signer"; exit 1; }
grep -q "certificate SHA-256 digest: $SIGNER\$" "$WORK/signer.txt" || { echo "the app is not signed with the project's key"; exit 1; }
mv "$WORK/signed.apk" "$SIGNED"
