#!/usr/bin/env bash
# Run the debug app in an emulator against a real server, take a screenshot of each
# screen for review, and check that sharing a story page to the app adds the story.
# Called by .github/workflows/android.yml inside the emulator runner.
set -euo pipefail

APK="${1:?path to app-debug.apk}"
OUT=apps/android/smoke-out
mkdir -p "$OUT"
API=http://127.0.0.1:8787/v1

HOST=0.0.0.0 PORT=8787 FICHOARD_DB="${RUNNER_TEMP:-/tmp}/smoke.db" NODE_OPTIONS=--disable-warning=ExperimentalWarning node apps/server/src/main.ts &
SERVER_PID=$!
for _ in $(seq 1 30); do curl -sf "$API/health" >/dev/null && break; sleep 1; done

TOKEN=$(curl -sf -X POST "$API/accounts" -H 'content-type: application/json' -d '{"username":"tester","password":"correct horse battery"}' | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).token')
curl -sf -X POST "$API/progress" -H "authorization: Bearer $TOKEN" -H 'content-type: application/json' -d '{
  "work": {"site": "ao3", "siteWorkId": "700001"}, "chapter": 2, "client": "smoke test",
  "meta": {"site": "ao3", "siteWorkId": "700001", "title": "An Invented Title", "authors": [{"name": "someone"}], "fandoms": ["Example Fandom"],
           "tags": ["Slow Burn"], "words": 12000, "chaptersPosted": 5, "chaptersPlanned": null, "complete": false, "updatedAt": "2026-01-01"}}' >/dev/null

shot() { sleep "$2"; adb exec-out screencap -p > "$OUT/$1.png"; echo "screenshot $1"; }

adb install -r "$APK"

# 1. First start: the app asks which server to use.
adb shell am start -W -n app.fichoard/.MainActivity
shot 01-setup 8

# 2. With a server: its sign-in screen. (The emulator reaches this machine at 10.0.2.2.)
adb shell am force-stop app.fichoard
adb shell am start -W -n app.fichoard/.MainActivity --es server http://10.0.2.2:8787
shot 02-sign-in 15

# 3. Signed in: Home, with the story seeded above.
adb shell am start -W -n app.fichoard/.MainActivity --es token "$TOKEN"
shot 03-home 12

# 4. "Share" from a browser on a story page.
adb shell "am start -W -a android.intent.action.SEND -t text/plain -n app.fichoard/.MainActivity --es android.intent.extra.TEXT 'Look at this https://archiveofourown.org/works/424242/chapters/1'"
shot 04-shared 12
status=$(curl -s -o /dev/null -w '%{http_code}' -H "authorization: Bearer $TOKEN" "$API/library/ao3/424242")
if [ "$status" != 200 ]; then echo "FAIL: the shared story did not reach the library (HTTP $status)"; exit 1; fi
echo "PASS: the shared story is in the library"

# 5. The server goes away: the app says so and offers a way forward.
kill "$SERVER_PID"
adb shell am force-stop app.fichoard
adb shell am start -W -n app.fichoard/.MainActivity
shot 05-server-unreachable 15
