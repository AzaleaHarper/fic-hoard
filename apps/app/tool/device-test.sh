#!/usr/bin/env bash
# The app on a device: runs integration_test/ on the Android device or emulator that adb sees,
# against a test environment started for it here (a real server with an invented hoard, and
# invented pages standing in for the fic sites) and stopped when it ends. In CI it is called
# inside the emulator runner (.github/workflows/app.yml).
#
#   bash tool/device-test.sh [out-dir]     what was on the screen, and the device's log, are
#                                          kept there when a test fails
set -uo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-build/device-test}"
mkdir -p "$OUT"
# The emulator's name for the machine it runs on (this machine's own address, 127.0.0.1:
# nothing here is offered to the network).
HOST=10.0.2.2

(cd ../.. && exec node tests/env/start.ts --empty --port 8787 --sites 8790 --hand 8793) > "$OUT/env.log" 2>&1 &
ENV_PID=$!
trap 'kill "$ENV_PID" 2>/dev/null || true' EXIT
for _ in $(seq 1 60); do
  curl -sf http://127.0.0.1:8787/v1/health > /dev/null && break
  kill -0 "$ENV_PID" 2>/dev/null || break
  sleep 1
done
if ! curl -sf http://127.0.0.1:8787/v1/health > /dev/null; then
  echo "The test environment did not start:"
  cat "$OUT/env.log"
  exit 1
fi

adb logcat -c || true
flutter test integration_test \
  --dart-define=TEST_SERVER="http://$HOST:8787" \
  --dart-define=TEST_HAND="http://$HOST:8793" \
  --dart-define=STAND_INS="archiveofourown.org=http://$HOST:8790,www.fanfiction.net=http://$HOST:8791,m.fanfiction.net=http://$HOST:8792"
STATUS=$?
if [ "$STATUS" -ne 0 ]; then
  adb exec-out screencap -p > "$OUT/failed.png" || true
  adb logcat -d > "$OUT/logcat.txt" || true
fi
exit "$STATUS"
