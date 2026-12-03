#!/usr/bin/env bash
# Runs a build that fetches what it builds with: `tool/fetch-retry.sh <command> [args...]`.
#
# Maven Central and Gradle's plugin portal turn away a machine that asks too often (status 429),
# and CI machines share their addresses with many others. A build turned away is tried again
# after a pause, three times in all. A build that failed for any other reason is not tried again:
# its own exit status is the answer.
set -uo pipefail

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
for attempt in 1 2 3; do
  "$@" 2>&1 | tee "$log"
  status=${PIPESTATUS[0]}
  [ "$status" -eq 0 ] && exit 0
  grep -q -E 'status code 429|Too Many Requests' "$log" || exit "$status"
  [ "$attempt" -lt 3 ] || exit "$status"
  echo "::warning::A source of the build's tools turned it away (429): trying again in $((attempt * 60)) s"
  sleep $((attempt * 60))
done
