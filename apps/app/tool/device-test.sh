#!/usr/bin/env bash
# The app on a device: runs integration_test/ on the Android device or emulator that adb sees,
# against a test environment started for it here (a real server with an invented hoard, invented
# pages standing in for the fic sites, and a hand for what only something outside the app can
# do) and stopped when it ends. In CI it is called inside the emulator runner
# (.github/workflows/app.yml).
#
#   bash tool/device-test.sh [out-dir] [old.apk]
#
#   out-dir   what was on the screen, and the device's log, are kept there when a test fails
#   old.apk   a debug build of the app before this one (apps/android): with it, the app is also
#             tested arriving as that app's update, over what it kept; and that app is tested
#             against a server that already serves this one to browsers (it shows the server's
#             pages), which needs this app built for the browser (tool/build-web.sh)
set -uo pipefail
# (A grep at the end of a pipe reads all it is given: `grep ... > /dev/null`, never `grep -q`. With
# pipefail, a grep that stops at its first match cuts off what writes to it, a screen's dump
# included, and the pipe fails although the grep found what it looked for.)
cd "$(dirname "$0")/.." || exit 1
OUT="${1:-build/device-test}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
OLD_APK="${2:-}"
# The emulator's name for the machine it runs on (this machine's own address, 127.0.0.1:
# nothing here is offered to the network).
HOST=10.0.2.2
API=http://127.0.0.1:8787/v1
APP=app.fichoard
# The longest one file of integration_test/ may take, built and run (in CI it takes under 10 min).
RUN_LIMIT="${RUN_LIMIT:-1200}"
# What shows a web page inside an app on this device, by its version ("124"; unread, the run
# stops). With too old a one the reader says what to update in place of reading, and the tests
# look for that.
WEB_VIEW="$(adb shell dumpsys webviewupdate 2>/dev/null | sed -n 's/.*Current WebView package[^:]*: *(\([^,]*\), *\([0-9]*\).*/\2/p' | head -1)"
echo "This device's web view: version ${WEB_VIEW:-unknown}"
# (Unread, every check below that depends on it would be skipped, or wrongly made, in silence.)
[ -n "$WEB_VIEW" ] || { echo "The web view's version could not be read from 'dumpsys webviewupdate'." >&2; exit 1; }
DEFINES=(
  --dart-define=TEST_WEB_VIEW="${WEB_VIEW:-0}"
  --dart-define=TEST_SERVER="http://$HOST:8787"
  --dart-define=TEST_HAND="http://$HOST:8799"
  --dart-define=STAND_INS="archiveofourown.org=http://$HOST:8790,www.fanfiction.net=http://$HOST:8791,m.fanfiction.net=http://$HOST:8792,forums.spacebattles.com=http://$HOST:8793"
)
ENV_PID=

# A test environment of its own for each part: nothing one part did is there for the next.
# (The server alone, unless the part says it wants the app's pages served too.)
start_env() {
  (cd ../.. && exec node tests/env/start.ts --empty --port 8787 --sites 8790 --hand 8799 "${2:---api-only}") > "$OUT/env-$1.log" 2>&1 &
  ENV_PID=$!
  for _ in $(seq 1 60); do
    curl -sf "$API/health" > /dev/null && return 0
    kill -0 "$ENV_PID" 2>/dev/null || break
    sleep 1
  done
  echo "The test environment did not start:"
  cat "$OUT/env-$1.log"
  exit 1
}
stop_env() {
  [ -n "$ENV_PID" ] || return 0
  kill "$ENV_PID" 2>/dev/null || true
  wait "$ENV_PID" 2>/dev/null || true
  ENV_PID=
}
trap stop_env EXIT

# What is on the screen, as Android describes it.
screen() { adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1 && adb shell cat /sdcard/ui.xml; }

# What Android lays over whatever is in front, and that hides this app from `screen`, is answered
# as a person answers it. True if there was something.
# - On a slow machine the emulator's own launcher can stop answering: its "isn't responding" box
#   is told to wait.
# - The first time an app puts the phone's bars away (the reader does, while a chapter is all
#   there is), Android says once how to bring them back ("Viewing full screen"): "Got it".
calm() {
  local at answer
  if printf '%s' "$1" | grep 't responding' > /dev/null; then
    answer='text="Wait"'
  elif printf '%s' "$1" | grep -F 'Viewing full screen' > /dev/null; then
    answer='text="Got it"'
  else
    return 1
  fi
  at="$(printf '%s' "$1" | sed 's/>/>\n/g' | grep -F "$answer" | grep -o -E 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | tr -c '0-9\n' ' ' | awk '$3 > $1 && $4 > $2 { print int(($1 + $3) / 2), int(($2 + $4) / 2); exit }')"
  # shellcheck disable=SC2086
  [ -z "$at" ] || adb shell input tap $at || true
  return 0
}

# Keeps what there is to look at, says why, and ends.
# Waits until the screen, as Android describes it, says some words: `on_screen <tries> <words>`.
# The description is then in NOW.
on_screen() {
  local _
  for _ in $(seq 1 "$1"); do
    NOW="$(screen || true)"
    if printf '%s' "$NOW" | grep -F "$2" > /dev/null; then return 0; fi
    calm "$NOW" || true
    sleep 1
  done
  return 1
}

# Presses what says some words on the screen described in NOW: the smallest thing that says them.
press() {
  local at
  at="$(printf '%s' "$NOW" | sed 's/>/>\n/g' | grep -F "$1" | grep -o -E 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | tr -c '0-9\n' ' ' | awk '$3 > $1 && $4 > $2 { area = ($3 - $1) * ($4 - $2); if (best == "" || area < least) { least = area; best = int(($1 + $3) / 2) " " int(($2 + $4) / 2) } } END { print best }')"
  [ -n "$at" ] || return 1
  # shellcheck disable=SC2086
  adb shell input tap $at
}

# Presses what says some words and waits for what that brings: `press_to <words> <tries> <then>`.
# Something Android lays over the app (see `calm`) can come between reading the screen and the
# press, and take the press, and the press can close it: nothing is left to show the press was
# lost. A press that works takes the screen away, so the words still there with nothing come, a
# while after, mean it did not land: pressed again (at most three times).
press_to() {
  local presses=1 waited=0 _
  press "$1" || return 1
  for _ in $(seq 1 "$2"); do
    NOW="$(screen || true)"
    if printf '%s' "$NOW" | grep -F "$3" > /dev/null; then return 0; fi
    calm "$NOW" || true
    waited=$((waited + 1))
    if [ "$waited" -ge 20 ] && [ "$presses" -lt 3 ] && printf '%s' "$NOW" | grep -F "$1" > /dev/null; then
      press "$1" || true
      presses=$((presses + 1))
      waited=0
    fi
    sleep 1
  done
  return 1
}

# True while the app is what the phone shows.
in_front() { adb shell dumpsys activity activities 2>/dev/null | grep 'ResumedActivity' | grep -F "$APP/" > /dev/null; }
# Waits until it is not.
behind() {
  local _
  for _ in $(seq 1 60); do
    in_front || return 0
    sleep 1
  done
  return 1
}

failed() {
  echo "FAILED: $2"
  adb exec-out screencap -p > "$OUT/$1-failed.png" || true
  # (And the screen as Android describes it: what `screen` was looking through.)
  screen > "$OUT/$1-failed-screen.xml" 2>/dev/null || true
  adb logcat -d > "$OUT/$1-logcat.txt" || true
  exit 1
}

# Waits until the device answers again, and has started.
device_back() {
  timeout 120 adb wait-for-device || return 1
  for _ in $(seq 1 120); do
    [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && return 0
    sleep 1
  done
  return 1
}

# Runs one file of integration_test/. A machine that runs an emulator sometimes loses it for a
# moment; when that happens as the test is being put on the device, nothing of the test has run.
# Then the device is waited for, made as the test expects to find it ($2, what does that), and
# the test begun once more. A test that began and failed has failed.
# True when the log of a run says nothing of any test: none passed, was skipped, or failed
# (failing to load is not a test failing).
never_began() {
  grep -q -F 'Failed to start Dart Development Service' "$1" && return 0
  grep -q -E '✅|⏭' "$1" && return 1
  grep -F '❌' "$1" | grep -v -F '❌ loading ' > /dev/null && return 1
  return 0
}

run() {
  local log="$OUT/$1-run.log" status attempt
  for attempt in 1 2; do
    adb logcat -c || true
    # (Bounded: a test that hangs, or an app that dies under it, leaves `flutter test` waiting
    # for ever; ended, it fails as any test does, and what was on the screen is kept.)
    timeout --kill-after=30 "$RUN_LIMIT" flutter test "integration_test/$1_test.dart" "${DEFINES[@]}" 2>&1 | tee "$log"
    status="${PIPESTATUS[0]}"
    [ "$status" -ne 0 ] || return 0
    # (A run that never began - the device dropped away, or `flutter test` never got its
    # connection to the app and waited out the limit - is begun again once, on a device made
    # ready again. One that began and failed is a failure.)
    if [ "$attempt" -eq 1 ] && never_began "$log"; then
      echo "The test never began: waiting for the device, and beginning again."
      device_back || failed "$1" "the device did not come back"
      "$2" || failed "$1" "the device could not be made ready again"
      continue
    fi
    [ "$status" -ne 124 ] || failed "$1" "integration_test/$1_test.dart did not end within $RUN_LIMIT s"
    failed "$1" "integration_test/$1_test.dart"
  done
}

# A phone the app has never been on.
never_installed() { adb uninstall "$APP" > /dev/null 2>&1 || true; }

start_env app
never_installed
run app never_installed
stop_env

[ -n "$OLD_APK" ] || exit 0

# The app before this one, on the phone of someone who chose their server in it, signed in, and
# set the reader view to their liking: it kept all of that in one file of settings.
start_env update
left_by_the_app_before() {
never_installed
adb install -r "$OLD_APK" || failed update "the app before this one could not be installed"
TOKEN="$(curl -sf -X POST "$API/sessions" -H 'content-type: application/json' -d '{"username":"reader","password":"correct horse battery"}' | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).token')"
[ -n "$TOKEN" ] || failed update "no sign-in to give the app before this one"
adb shell "run-as $APP sh -c 'mkdir -p shared_prefs && cat > shared_prefs/fichoard.xml'" <<XML || failed update "the settings of the app before this one could not be written"
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="server">http://$HOST:8787</string>
    <string name="session">$TOKEN</string>
    <string name="reader.theme">sepia</string>
    <string name="reader.font">sans</string>
    <int name="reader.size" value="24" />
    <int name="reader.weight" value="400" />
    <string name="reader.spacing">1.75</string>
    <int name="reader.margin" value="22" />
    <boolean name="reader.justify" value="true" />
    <boolean name="reader.colours" value="true" />
</map>
XML
# That is where that app looks: started, it has its server (it shows the server's page, or says
# it could not reach it, or that this device's web view is too old to show it), and does not ask
# for one.
adb shell am start -W -n "$APP/.MainActivity" || failed update "the app before this one did not start"
HAS_SERVER=
for _ in $(seq 1 90); do
  NOW="$(screen || true)"
  if calm "$NOW"; then
    sleep 1
    continue
  fi
  if printf '%s' "$NOW" | grep -e 'android.webkit.WebView' -e "$HOST:8787" -e 'Update Android System WebView' > /dev/null; then
    HAS_SERVER=yes
    break
  fi
  if printf '%s' "$NOW" | grep 'android.widget.EditText' > /dev/null; then break; fi
  sleep 1
done
[ -n "$HAS_SERVER" ] || failed update "the app before this one did not take the settings written for it"
adb shell am force-stop "$APP"
# And in that app's reader they had signed in on a fic site: the site gave the phone's web view
# a cookie to know them by, which the web view keeps for the app (and so for this one).
# (A build of that app for testing opens its reader on a page it is given, read as the page of
# the site it stands in for. Not on a phone whose web view that reader refuses as too old.)
if ! { [ "${WEB_VIEW:-0}" -gt 0 ] && [ "${WEB_VIEW:-0}" -lt 105 ]; }; then
  adb shell am start -W -n "$APP/.MainActivity" --es read "http://$HOST:8790/users/login" --es pretend "https://archiveofourown.org/users/login" || failed update "the reader of the app before this one did not start"
  KEPT=
  for _ in $(seq 1 120); do
    # (The web view writes what it keeps to the phone a little after it is given it.)
    if adb shell "run-as $APP sh -c 'grep -r -l stand_in_reader app_webview 2>/dev/null'" 2>/dev/null | grep . > /dev/null; then
      KEPT=yes
      break
    fi
    calm "$(screen || true)" || true
    sleep 1
  done
  [ -n "$KEPT" ] || failed update "the web view of the app before this one did not keep the fic site's cookie"
  adb shell am force-stop "$APP"
fi
# (So that the app is installed over it whatever was installed here before.)
adb shell rm -f "/data/local/tmp/sky.$APP.sha1"
}
left_by_the_app_before

# Then its update arrives: this app, installed over it.
run update left_by_the_app_before
# It was an update, and not this app put on an emptied phone: the first is kept from then.
adb shell dumpsys package "$APP" > "$OUT/update-package.txt" 2>&1 || true
stop_env

# What only the phone does to an app, done to the app as people have it (not to a test wrapped
# around it; built, as the tests are, to show the fic sites' stand-ins), from outside, looking at
# the screen as Android describes it.
# (Not on a phone whose web view is too old to read with: there is no chapter to come back to.)
if ! { [ "${WEB_VIEW:-0}" -gt 0 ] && [ "${WEB_VIEW:-0}" -lt 105 ]; }; then
  start_env put-away
  # (Signed in without a keyboard: over the app before it, it is, as the update showed.)
  left_by_the_app_before
  if ! flutter build apk --debug "${DEFINES[@]}" --dart-define=SCREEN_DESCRIBED=true > "$OUT/put-away-build.log" 2>&1; then
    tail -30 "$OUT/put-away-build.log"
    failed put-away "the app could not be built"
  fi
  adb install -r build/app/outputs/flutter-apk/app-debug.apk || failed put-away "the app could not be installed over the one before it"
  # (As pressing its picture among the phone's apps starts it.)
  from_its_picture() { adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$APP/.MainActivity"; }
  from_its_picture || failed put-away "the app did not start"
  on_screen 180 'Continue at chapter 3' || failed put-away "the app did not come to Home, signed in"
  press_to 'Continue at chapter 3' 120 'Invented paragraph 1 of a sample chapter' || failed put-away "the chapter did not come to the screen"

  # The reader goes to something else on the phone, and the phone, wanting the memory, ends the
  # app behind their back. Coming back, they are in their chapter, not at the app's first screen.
  WAS="$(adb shell pidof "$APP" | tr -d '\r')"
  adb shell input keyevent KEYCODE_HOME
  behind || failed put-away "the app stayed in front when the reader left it"
  ENDED=
  for _ in $(seq 1 60); do
    # (As Android ends an app for its memory: only one that is out of sight, and with what it
    # was showing kept for it.)
    adb shell am kill "$APP" || true
    if [ -z "$(adb shell pidof "$APP" | tr -d '\r')" ]; then
      ENDED=yes
      break
    fi
    sleep 1
  done
  [ -n "$WAS" ] && [ -n "$ENDED" ] || failed put-away "the phone did not end the app while it was out of sight"
  from_its_picture || failed put-away "the app did not start again"
  on_screen 120 'Invented paragraph 1 of a sample chapter' || failed put-away "back from being ended by the phone, the app was not in the chapter"
  NOW_IS="$(adb shell pidof "$APP" | tr -d '\r')"
  [ -n "$NOW_IS" ] && [ "$NOW_IS" != "$WAS" ] || failed put-away "the app was not started anew"
  adb exec-out screencap -p > "$OUT/put-away-back.png" || true
  # And the app is still under the chapter: Back leaves the reader for Home.
  adb shell input keyevent KEYCODE_BACK
  on_screen 60 'Continue at chapter 3' || failed put-away "Back did not leave the reader for Home, after the phone had ended the app"

  # A link to a fic pressed somewhere else on the phone and opened with the app is read in it;
  # closing it leaves the reader where they pressed the link, not in this app.
  adb shell input keyevent KEYCODE_HOME
  behind || failed put-away "the app stayed in front when the reader left it"
  adb shell am start -W -n "$APP/.MainActivity" -a android.intent.action.VIEW -d 'https://archiveofourown.org/works/1234567/chapters/333' || failed put-away "the link could not be opened with the app"
  on_screen 120 'Invented paragraph 1 of a sample chapter' || failed put-away "the fic of a link opened with the app did not come to the screen"
  adb shell input keyevent KEYCODE_BACK
  behind || failed put-away "closing a fic opened from somewhere else left the reader in this app"
  # (And the app, opened later, is at Home: not in that fic.)
  from_its_picture || failed put-away "the app did not come back"
  on_screen 60 'Continue at chapter 3' || failed put-away "after a fic opened from somewhere else was closed, the app was not at Home"

  # And a link that starts the app (it was not running at all) is read in it, and is still there
  # once the app has found out who is signed in.
  adb shell am force-stop "$APP"
  adb shell am start -W -n "$APP/.MainActivity" -a android.intent.action.VIEW -d 'https://archiveofourown.org/works/1234567/chapters/333' || failed put-away "the link could not start the app"
  on_screen 180 'Invented paragraph 1 of a sample chapter' || failed put-away "the fic of a link that started the app did not come to the screen"
  # (By the clock, to see that something does not happen: the chapter is not taken away again.)
  for _ in 1 2 3 4 5; do
    sleep 2
    on_screen 5 'Invented paragraph 1 of a sample chapter' || failed put-away "the fic of a link that started the app did not stay on the screen"
  done

  # Closed by the reader (swiped away: nothing of it is kept) and opened again from its picture: Home,
  # with the fic that was being read first, a press from its chapter.
  adb shell am force-stop "$APP"
  from_its_picture
  on_screen 120 'Continue reading' || failed put-away "opened again after being closed, the app was not at Home"
  on_screen 10 'Continue at chapter 3' || failed put-away "opened again after being closed, Home did not offer the fic being read"
  adb exec-out screencap -p > "$OUT/put-away-reopened.png" || true
  press_to 'Continue at chapter 3' 120 'Invented paragraph 1 of a sample chapter' || failed put-away "Continue did not open the chapter"
  adb shell am force-stop "$APP"
  stop_env
fi

# The app before this one, on a phone its update has not reached yet, when its server already
# serves this app to browsers: that app shows the server's pages, so it shows this app, in the
# phone's web view. Someone signed in there stays signed in (this app takes over the sign-in the
# pages before it kept), and this app tells that app who is signed in, as those pages did: its
# reader needs to know. Seen from outside: the sign-in arrives in that app's settings.
# (Not on a phone whose web view that app itself refuses as too old.)
if [ "${WEB_VIEW:-0}" -lt 105 ]; then
  echo "This device's web view is older than the app before this one runs with: not tested inside it."
  exit 0
fi
[ -f build/web/main.dart.js ] || failed old-shell "this app is not built for the browser (tool/build-web.sh)"
start_env old-shell --with-pages
adb uninstall "$APP" > /dev/null 2>&1 || true
adb install -r "$OLD_APK" || failed old-shell "the app before this one could not be installed"
TOKEN="$(curl -sf -X POST "$API/sessions" -H 'content-type: application/json' -d '{"username":"reader","password":"correct horse battery"}' | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).token')"
[ -n "$TOKEN" ] || failed old-shell "no sign-in to give the pages before these"
# (A build of that app for testing takes its server, and a sign-in to put where the pages before
# these kept theirs, from how it is started.)
adb shell am start -W -n "$APP/.MainActivity" --es server "http://$HOST:8787" --es token "$TOKEN" || failed old-shell "the app before this one did not start"
TOLD=
for _ in $(seq 1 180); do
  if adb shell "run-as $APP cat shared_prefs/fichoard.xml" 2>/dev/null | grep -F "name=\"session\">$TOKEN<" > /dev/null; then
    TOLD=yes
    break
  fi
  calm "$(screen || true)" || true
  sleep 1
done
[ -n "$TOLD" ] || failed old-shell "inside the app before this one, this app did not say who is signed in"
# And it is on the screen there: Home, with the fic the test environment's reader is reading, as
# the phone itself describes the screen (what a screen reader would be given). A picture is kept,
# for review.
DRAWN=
for _ in $(seq 1 90); do
  NOW="$(screen || true)"
  if printf '%s' "$NOW" | grep -F 'Continue at chapter 3' > /dev/null; then
    DRAWN=yes
    break
  fi
  calm "$NOW" || true
  sleep 1
done
[ -n "$DRAWN" ] || failed old-shell "inside the app before this one, this app's Home did not come to the screen"
adb exec-out screencap -p > "$OUT/old-shell.png" || true
adb shell am force-stop "$APP"
adb uninstall "$APP" > /dev/null 2>&1 || true
stop_env

