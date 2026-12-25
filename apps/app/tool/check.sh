#!/bin/bash
# The checks CI runs, runnable locally (`mise run check`). Runs every step and exits 1 if any
# failed, listing which.
cd "$(dirname "$0")/.." || exit 1
failed=()
run() {
  local label="$1"
  shift
  echo ">> $label"
  "$@" || failed+=("$label")
}
# `dart fix --dry-run` exits 0 even when it proposes fixes, so read its verdict.
fix_check() {
  local out
  out="$(dart fix --dry-run 2>&1)"
  grep -q 'Nothing to fix' <<<"$out" && return 0
  echo "$out"
  return 1
}
run "format" dart format --output=none --set-exit-if-changed lib test
run "dart fix" fix_check
run "analyze" flutter analyze --fatal-infos
run "test" flutter test
# The pictures the README shows are screens of the app as it is today. (The run above has just
# drawn every screen, but with this machine's own clock; these are drawn once more by UTC's.)
run "the README's pictures" bash tool/readme-pictures.sh --check
# The app's own logic once more as a browser runs it: whole numbers and dates are not the same
# there, and a sum that is right on a phone can be wrong in a page.
in_browser() {
  if [ -z "${CHROME_EXECUTABLE:-}" ] && ! command -v google-chrome >/dev/null; then
    CHROME_EXECUTABLE="$(ls -d "$HOME"/.cache/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell 2>/dev/null | tail -1)"
    export CHROME_EXECUTABLE
  fi
  flutter test --platform chrome test/domain test/application test/infrastructure
}
run "test (logic, in a browser)" in_browser
if ((${#failed[@]})); then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "All checks passed."
