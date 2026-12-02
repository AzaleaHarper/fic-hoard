#!/usr/bin/env bash
# Run the app in an emulator against a real server, take a screenshot of each screen
# for review, and check what can be checked from outside the app.
# Called by .github/workflows/android.yml inside the emulator runner.
#
#   ci-smoke.sh <apk>                 the debug app: every screen, and sharing a story
#   MODE=release ci-smoke.sh <apk>    a released app: first start, typing the address, sign-in
set -euo pipefail

APK="${1:?path to the apk}"
MODE="${MODE:-debug}"
OUT="apps/android/smoke-out/$MODE"
mkdir -p "$OUT"
API=http://127.0.0.1:8787/v1

HOST=0.0.0.0 PORT=8787 FICHOARD_DB="${RUNNER_TEMP:-/tmp}/smoke-$MODE.db" NODE_OPTIONS=--disable-warning=ExperimentalWarning node apps/server/src/main.ts &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null || true' EXIT
for _ in $(seq 1 30); do curl -sf "$API/health" >/dev/null && break; sleep 1; done

TOKEN=$(curl -sf -X POST "$API/accounts" -H 'content-type: application/json' -d '{"username":"tester","password":"correct horse battery"}' | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).token')
curl -sf -X POST "$API/progress" -H "authorization: Bearer $TOKEN" -H 'content-type: application/json' -d '{
  "work": {"site": "ao3", "siteWorkId": "700001"}, "chapter": 2, "client": "smoke test",
  "meta": {"site": "ao3", "siteWorkId": "700001", "title": "An Invented Title", "authors": [{"name": "someone"}], "fandoms": ["Example Fandom"],
           "tags": ["Slow Burn"], "words": 12000, "chaptersPosted": 5, "chaptersPlanned": null, "complete": false, "updatedAt": "2026-01-01"}}' >/dev/null

shot() { sleep "$2"; adb exec-out screencap -p > "$OUT/$1.png"; echo "screenshot $MODE/$1"; }
# The words on screen, native or inside the web view, as an accessibility service would read them.
# Empty when nothing can be read (a web view does not always expose its text).
screen_text() { { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 && adb shell cat /sdcard/ui.xml | tr '>' '>\n' | grep -o -E '(text|content-desc)="[^"]+"' | cut -d'"' -f2 | tr '\n' '|'; } || true; }
fail() { echo "FAIL: $1"; echo "on screen: $(screen_text)"; exit 1; }

adb uninstall app.fichoard >/dev/null 2>&1 || true   # a copy signed with another key cannot be replaced in place
adb install "$APK"

# 1. First start: the app asks which server to use.
adb shell am start -W -n app.fichoard/.MainActivity
shot 01-setup 8
screen_text | grep -q 'Server address' || fail "the first-start screen did not appear"

# 2. Type the address as a person would and press Go. (The emulator reaches this machine at 10.0.2.2.)
adb shell input tap 540 650
sleep 1
adb shell input text 'http://10.0.2.2:8787'
adb shell input keyevent 66
shot 02-sign-in 15
text="$(screen_text)"
case "$text" in *'Server address'*) fail "typing the address and pressing Go did not leave the first-start screen";; esac
case "$text" in *'Keep track of the stories'*) echo "PASS: the server's sign-in screen is showing";; *) echo "note: could not read the web view's text; see the screenshot ($text)";; esac

if [ "$MODE" != debug ]; then exit 0; fi

# 3. Signed in: Home, with the story seeded above. (Debug builds accept a sign-in from the test.)
adb shell am start -W -n app.fichoard/.MainActivity --es token "$TOKEN"
shot 03-home 12

# 4. "Share" from a browser on a story page.
adb shell "am start -W -a android.intent.action.SEND -t text/plain -n app.fichoard/.MainActivity --es android.intent.extra.TEXT 'Look at this https://archiveofourown.org/works/424242/chapters/1'"
shot 04-shared 12
status=$(curl -s -o /dev/null -w '%{http_code}' -H "authorization: Bearer $TOKEN" "$API/library/ao3/424242")
[ "$status" = 200 ] || fail "the shared story did not reach the library (HTTP $status)"
echo "PASS: the shared story is in the library"

# 5. The server goes away: the app says so and offers a way forward.
kill "$SERVER_PID"
adb shell am force-stop app.fichoard
adb shell am start -W -n app.fichoard/.MainActivity
shot 05-server-unreachable 15
screen_text | grep -q 'could not reach your server' || fail "an unreachable server was not explained"
echo "PASS: an unreachable server is explained"
