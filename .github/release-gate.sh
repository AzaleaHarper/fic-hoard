#!/usr/bin/env bash
# Refuses a release of a commit that has not passed CI: waits for this commit's App and Managers
# runs (pushed to main) and goes on only if each ended in success. A run cancelled by a later push
# is not a pass. The newest run of each is the one asked about: where the monthly run, or one
# started by hand, came after the push's, it is that one, and a commit whose newest run failed
# is not released until a run of it passes (run its failed jobs again).
# Needs GH_TOKEN with actions: read, GITHUB_REPOSITORY and GITHUB_SHA.
#
#   release-gate.sh [minutes to wait for the runs, 100] [minutes before "no run at all", 10]
set -u

WAIT_MINUTES="${1:-100}"
NONE_MINUTES="${2:-10}"
PAUSE="${GATE_PAUSE:-60}"
WORKFLOWS=(App Managers)

started=$(date +%s)
while :; do
  waiting=0
  for workflow in "${WORKFLOWS[@]}"; do
    # The newest run of the workflow for this commit.
    if ! run=$(gh run list -R "$GITHUB_REPOSITORY" --commit "$GITHUB_SHA" --workflow "$workflow" \
      --limit 1 --json status,conclusion,url -q '.[] | "\(.status) \(.conclusion) \(.url)"'); then
      echo "could not ask GitHub about the $workflow runs of $GITHUB_SHA"
      exit 1
    fi
    read -r status conclusion url <<<"$run"
    if [ -z "${status:-}" ]; then
      if [ $(( $(date +%s) - started )) -ge $((NONE_MINUTES * 60)) ]; then
        echo "$workflow never ran for $GITHUB_SHA: release a commit CI has passed (pushed to main)"
        exit 1
      fi
      waiting=1
    elif [ "$status" != completed ]; then
      waiting=1
    elif [ "$conclusion" != success ]; then
      echo "$workflow ended $conclusion for $GITHUB_SHA ($url): not released"
      exit 1
    fi
  done
  if [ "$waiting" = 0 ]; then
    echo "App and Managers passed for $GITHUB_SHA"
    exit 0
  fi
  if [ $(( $(date +%s) - started )) -ge $((WAIT_MINUTES * 60)) ]; then
    echo "CI for $GITHUB_SHA did not finish within $WAIT_MINUTES minutes: not released"
    exit 1
  fi
  sleep "$PAUSE"
done
