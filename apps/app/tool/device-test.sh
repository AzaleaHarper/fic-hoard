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
# A machine that runs an emulator sometimes loses it for a moment. What adb was asked in that
# moment never reached the device, and adb says so: the device is waited for, and it is asked again.
adb() {
  local said status attempt
  said="$(mktemp)"
  for attempt in 1 2 3; do
    command adb "$@" 2> "$said"
    status=$?
    [ "$status" -ne 0 ] && [ "$attempt" -lt 3 ] || break
    grep -E 'device offline|no devices/emulators found|device .* not found' "$said" > /dev/null || break
    echo "(The device was gone for a moment: adb is asked again.)" >&2
    timeout 60 adb wait-for-device || break
  done
  cat "$said" >&2
  rm -f "$said"
  return "$status"
}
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
# (The server alone, unless the part says what else it wants: start_env <name> [what npm run env takes].)
start_env() {
  local name="$1" more
  shift
  more=("${@:---api-only}")
  (cd ../.. && exec node tests/env/start.ts --empty --port 8787 --sites 8790 --hand 8799 "${more[@]}") > "$OUT/env-$name.log" 2>&1 &
  ENV_PID=$!
  for _ in $(seq 1 60); do
    curl -sf "$API/health" > /dev/null && return 0
    kill -0 "$ENV_PID" 2>/dev/null || break
    sleep 1
  done
  echo "The test environment did not start:"
  cat "$OUT/env-$name.log"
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

# The phone checking the reader's fics for new chapters, with the app not running at all, and the
# notification it shows. As people have it, and from outside, as above; what is told and what is
# not is tested without a phone (test/application/updates). A thing that does not hold is written
# down with what was on the screen, and the rest is still tried: `problem <picture> <what>`.
PROBLEMS=0
problem() {
  PROBLEMS=$((PROBLEMS + 1))
  echo "DOES NOT HOLD: $2"
  adb exec-out screencap -p > "$OUT/checks-problem-$PROBLEMS-$1.png" || true
  screen > "$OUT/checks-problem-$PROBLEMS-$1.xml" 2>/dev/null || true
}
# Looks down the page for some words: `scroll_to <words>`. The screen is then in NOW.
scroll_to() {
  local _
  for _ in $(seq 1 20); do
    if on_screen 2 "$1"; then return 0; fi
    adb shell input swipe 540 1500 540 800 500
  done
  return 1
}
# The notification of the app that the phone holds, if it does; and its lines, as the phone has them.
notified() { adb shell dumpsys notification --noredact > "$OUT/checks-notifications.txt" 2>&1; grep -F 'NotificationRecord(' "$OUT/checks-notifications.txt" | grep -F "pkg=$APP " > /dev/null; }
says_notice() { grep -F "$1" "$OUT/checks-notifications.txt" > /dev/null; }
# How the checks so far have ended, as the app's Android code logs it, one line each.
ends() { adb logcat -d -s FicHoardChecks:I 2>/dev/null | tr -d '\r' | grep -F 'a check ended: ' | sed 's/.*a check ended: //'; }
# Waits until one more has ended than had before, and says how in END: `check_ended <before> <seconds>`.
check_ended() {
  local _
  for _ in $(seq 1 "$2"); do
    if [ "$(ends | wc -l)" -gt "$1" ]; then
      END="$(ends | tail -n 1)"
      return 0
    fi
    sleep 1
  done
  return 1
}
# Has the phone make the check now (as it would by itself, some time in a day), and waits for its end.
check_now() {
  local ran before
  before="$(ends | wc -l)"
  ran="$(adb shell cmd jobscheduler run -f "$APP" 1 2>&1 | tr -d '\r')"
  # (What Android's own command says when it has set the work going; anything else is its refusal.)
  case "$ran" in *'Running job'*) ;; *) echo "The phone would not run the check: $ran"; return 1 ;; esac
  check_ended "$before" 240 && return 0
  echo "The check did not end."
  return 1
}
keyguard() { adb shell dumpsys activity activities 2>/dev/null | grep -i 'KeyguardShowing=true' > /dev/null; }
# Waits until the phone is locked (`locked 0`) or not (`locked 1`).
locked() {
  local _ is
  for _ in $(seq 1 30); do
    keyguard; is=$?
    [ "$is" -ne "$1" ] || return 0
    sleep 1
  done
  return 1
}

# Whether the phone's Wi-Fi is so (`wifi enabled`: and joined), waiting a while for it: `wifi <enabled|disabled> <seconds>`.
wifi() {
  local _
  for _ in $(seq 1 "$2"); do
    if adb shell dumpsys wifi 2>/dev/null | grep -F "Wi-Fi is $1" > /dev/null; then
      [ "$1" = enabled ] || return 0
      # (Only the networks there are now: what the phone has written down of earlier ones stands elsewhere on a line.)
      if adb shell dumpsys connectivity 2>/dev/null | grep -E '^ *NetworkAgentInfo' | grep -F 'WIFI' | grep -F 'VALIDATED' > /dev/null; then return 0; fi
    fi
    sleep 1
  done
  return 1
}

start_env checks --api-only --behind
left_by_the_app_before
if ! flutter build apk --debug "${DEFINES[@]}" --dart-define=SCREEN_DESCRIBED=true > "$OUT/checks-build.log" 2>&1; then
  tail -30 "$OUT/checks-build.log"
  failed checks "the app could not be built"
fi
adb install -r build/app/outputs/flutter-apk/app-debug.apk || failed checks "the app could not be installed over the one before it"
SDK="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
adb logcat -G 16M > /dev/null 2>&1 || true
adb logcat -c || true
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$APP/.MainActivity" || failed checks "the app did not start"
on_screen 180 'New since you last looked' || failed checks "the app did not come to Home, signed in"

# Off until the reader turns it on: only then is the phone asked for anything, and are they asked
# whether the app may notify them (by phones that ask: Android 13 and later).
adb shell dumpsys jobscheduler > "$OUT/checks-jobs-before.txt" 2>&1 || true
if grep -F "$APP/.Checks" "$OUT/checks-jobs-before.txt" > /dev/null; then problem before "the phone was asked to make checks before the reader turned them on"; fi
press_to 'Account' 60 'Sign out' || failed checks "Account did not open"
scroll_to 'Check my fics for new chapters' || failed checks "Account has no switch for the checks"
# (On Wi-Fi the phone makes the first check the moment it is asked for them, with the app still
# open. Without, it has to wait: the first is then made below, with the app closed. Android 8 does
# not let a test turn Wi-Fi off: there the first is made at once, and finds nothing, as nothing is
# known yet and its web view is too old to read a page with.)
adb shell svc wifi disable > /dev/null 2>&1 || true
OFFLINE=
if wifi disabled 20; then OFFLINE=yes; elif [ "$SDK" -ge 29 ]; then failed checks "the phone's Wi-Fi could not be turned off"; fi
press 'Check my fics for new chapters' || failed checks "the switch for the checks could not be pressed"
if [ "$SDK" -ge 33 ]; then
  on_screen 60 'permission_allow_button' || failed checks "the phone did not ask whether the app may notify"
  adb exec-out screencap -p > "$OUT/checks-1-asked.png" || true
  press 'permission_allow_button' || failed checks "the phone's question could not be answered"
fi
if [ -n "$OFFLINE" ]; then
  scroll_to 'No check yet' || problem turned-on "turned on, Account does not say that there has been no check yet"
else
  check_ended 0 60 || problem at-once "turned on with Wi-Fi there, the phone made no check"
  scroll_to 'Last check: ' || problem turned-on "a check made with Account open is not told of there"
  if [ "$WEB_VIEW" -gt 0 ] && [ "$WEB_VIEW" -lt 105 ]; then
    scroll_to 'or newer is needed' || problem old-web-view "Account does not say that this phone's web view is too old to read fics with"
  fi
fi
adb exec-out screencap -p > "$OUT/checks-2-turned-on.png" || true
if printf '%s' "$NOW" | grep -F 'Open notification settings' > /dev/null; then problem allowed "allowed to notify, the app says that it is not"; fi
adb shell dumpsys jobscheduler > "$OUT/checks-jobs.txt" 2>&1 || true
grep -F "$APP/.Checks" "$OUT/checks-jobs.txt" > /dev/null || failed checks "the phone was not asked to make the checks"
# (Kept by the phone through a restart: what it says of the work it was given.)
if ! grep -F -A 40 "$APP/.Checks" "$OUT/checks-jobs.txt" | grep -F 'PERSISTED' > /dev/null; then problem persisted "the phone does not say that it keeps the checks through a restart"; fi

# What the server says, asked as the reader from here (a sign-in of this script's own).
LOOKS="$(curl -sf -X POST "$API/sessions" -H 'content-type: application/json' -d '{"username":"reader","password":"correct horse battery"}' | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).token')"
[ -n "$LOOKS" ] || failed checks "no sign-in to look at the server with"
posted() { curl -sf "$API/library" -H "authorization: Bearer $LOOKS" | node -pe 'JSON.parse(require("fs").readFileSync(0, "utf8")).entries.find((e) => e.work.siteWorkId === "1234567").work.chaptersPosted'; }
# Somebody else's app tells the server that the fic now has some number of chapters.
somebody_saw() { curl -sf -X POST "$API/observations" -H "authorization: Bearer $LOOKS" -H 'content-type: application/json' -d "{\"works\":[{\"site\":\"ao3\",\"siteWorkId\":\"1234567\",\"title\":\"An Invented Title\",\"chaptersPosted\":$1,\"updatedAt\":\"$2\"}]}" > /dev/null; }
[ "$(posted)" = 2 ] || failed checks "before any check, the server already knew of the new chapter: $(posted)"
# (With a web view too old to read a page with, a check reads none, and tells what others have found.)
READS=yes
if [ "$WEB_VIEW" -gt 0 ] && [ "$WEB_VIEW" -lt 105 ]; then
  READS=
  somebody_saw 3 2024-03-04 || failed checks "the server could not be told of a chapter"
fi

# The reader leaves the app, and the phone ends it (as for its memory: not "force stop", which also
# takes away what an app asked the phone to do).
adb shell input keyevent KEYCODE_HOME
behind || failed checks "the app stayed in front when the reader left it"
ENDED=
for _ in $(seq 1 60); do
  # (For the phone's one user, by number: Android 8 takes "every user" for no app at all, and ends nothing.)
  adb shell am kill --user 0 "$APP" || true
  if [ -z "$(adb shell pidof "$APP" | tr -d '\r')" ]; then
    ENDED=yes
    break
  fi
  sleep 1
done
[ -n "$ENDED" ] || failed checks "the phone did not end the app while it was out of sight"

# The check: the new chapter is read off the fic's page, the server is told, and so is the reader.
# The phone has Wi-Fi again, and makes it by itself. (An emulator does not always join its Wi-Fi
# again, asked to or not. Then, and on Android 8, the phone is told to make the check.)
MADE=
if [ -n "$OFFLINE" ]; then
  [ "$(ends | wc -l)" -eq 0 ] || problem waits "a check was made without Wi-Fi, which the reader did not allow"
  adb shell svc wifi enable
  sleep 5
  adb shell cmd wifi connect-network AndroidWifi open > /dev/null 2>&1 || true
  if wifi enabled 90; then
    if check_ended 0 120; then
      MADE=yes
      echo "(On Wi-Fi again, the phone made the check by itself.)"
    else
      problem itself "on Wi-Fi again, the phone did not make the check by itself"
    fi
  else
    echo "(The phone did not join its Wi-Fi again: that it then checks by itself is not seen here.)"
  fi
fi
[ -n "$MADE" ] || check_now || failed checks "no check was made with the app closed"
[ "$END" = done ] || problem ended "with the app closed, the check ended as '$END'"
if in_front; then problem front "the check brought the app to the front"; fi
[ "$(posted)" = 3 ] || problem server "the server did not learn of the new chapter: $(posted)"
if [ -n "$READS" ]; then
  # (By the app's web view, which is signed in there since the app before this one.)
  case "$(curl -sf -X POST http://127.0.0.1:8799/signed-in --data-binary 'archiveofourown.org')" in
    *'/works/1234567'*) ;;
    *) problem page "the fic's page was not asked for by the app's own web view" ;;
  esac
  # The other fic's site refused it, being asked too often, and said how many seconds to wait: that
  # is kept (tests/env/sites.ts says 50,000; without it, a check waits 43,200).
  adb shell "run-as $APP cat shared_prefs/FlutterSharedPreferences.xml" 2>/dev/null | grep -F 'checkMemory' > "$OUT/checks-memory.txt" || true
  grep -E 'ffn[^]]*50000' "$OUT/checks-memory.txt" > /dev/null || problem wait "how long the site said to wait did not reach the check"
fi
notified || failed checks "there was no notification"
says_notice '1 fic has news' || problem title "the notification does not say how many fics have news"
says_notice 'An Invented Title: 1 new chapter' || problem line "the notification does not name the fic"
grep -F 'NotificationRecord(' "$OUT/checks-notifications.txt" | grep -F "pkg=$APP " | grep -F 'vis=SECRET' > /dev/null || problem secret "the phone was not told to keep the notification off a locked screen"
cp "$OUT/checks-notifications.txt" "$OUT/checks-notifications-first.txt"

# Seen by the reader, and pressed: the hoard, with the fic first.
adb shell cmd statusbar expand-notifications
on_screen 60 '1 fic has news' || failed checks "the notification is not among the phone's"
# (Drawn, and at rest: the shade slides down.)
sleep 3
adb exec-out screencap -p > "$OUT/checks-3-notification-unlocked.png" || true
press_to '1 fic has news' 180 'New in 1 fic' || failed checks "the notification did not open the hoard with its fic first"
adb exec-out screencap -p > "$OUT/checks-4-pressed.png" || true
printf '%s' "$NOW" | grep -F 'An Invented Title' > /dev/null || problem pressed "the fic is not on the screen the notification opened"
if notified; then problem pressed-gone "the notification is still there after it was pressed"; fi

# With the app open, the app makes the check itself. One more chapter: that one alone is news, not
# the one told before.
WAS="$(adb shell pidof "$APP" | tr -d '\r')"
somebody_saw 4 2024-04-05 || failed checks "the server could not be told of another chapter"
if check_now; then
  [ "$END" = done ] || problem open-ended "with the app open, the check ended as '$END'"
  [ "$(adb shell pidof "$APP" | tr -d '\r')" = "$WAS" ] || problem open-process "with the app open, the check was not made by it"
  if notified; then
    says_notice 'An Invented Title: 1 new chapter' || problem open-line "the second notification does not tell of the one chapter since the first"
  else
    problem open-notice "with the app open, there was no notification of the chapter since the first"
  fi
else
  problem open "with the app open, no check was made"
fi

# On a locked phone there is nothing of it. (Locked with a number: a phone with none has nobody to
# keep it from, and shows everything.) Another notification, of the phone's own command, is there
# to compare with where the phone can make one.
adb shell input keyevent KEYCODE_HOME
adb shell "cmd notification post -t 'A notification to compare with' compare 'From the phone itself'" > /dev/null 2>&1 || true
if adb shell locksettings set-pin 1234 | tr -d '\r' | grep -i 'set to' > /dev/null; then
  adb shell input keyevent KEYCODE_SLEEP
  # (By the clock: a phone put to sleep other than by its button locks itself a moment later.)
  sleep 8
  adb shell input keyevent KEYCODE_WAKEUP
  if locked 0; then
    sleep 3
    adb exec-out screencap -p > "$OUT/checks-5-notification-locked.png" || true
    screen > "$OUT/checks-5-notification-locked.xml" 2>/dev/null || true
    if [ ! -s "$OUT/checks-5-notification-locked.xml" ]; then
      problem locked-unread "what a locked phone shows could not be read"
    elif grep -F -e 'has news' -e 'An Invented Title' -e 'Fic Hoard' "$OUT/checks-5-notification-locked.xml" > /dev/null; then
      problem locked "a locked phone shows the notification"
    fi
    grep -F 'compare with' "$OUT/checks-5-notification-locked.xml" > /dev/null && echo "(The other notification is shown there.)" || echo "(No other notification was there to compare with: see the picture.)"
    notified || problem locked-gone "the notification was gone, so the locked phone showed nothing of it for that reason"
  else
    problem lock "the phone could not be locked"
  fi
  adb shell wm dismiss-keyguard || true
  sleep 2
  adb shell input text 1234
  adb shell input keyevent KEYCODE_ENTER
  locked 1 || problem unlock "the phone could not be unlocked again"
  adb shell locksettings clear --old 1234 || true
else
  problem pin "the phone could not be given a number to lock it with"
fi

# Turned off: the phone is asked for no more, and what it showed is gone.
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$APP/.MainActivity" || true
if on_screen 120 'Account' && press_to 'Account' 60 'Sign out' && scroll_to 'Check my fics for new chapters'; then
  scroll_to 'Last check: ' || problem last "Account does not say when the last check was"
  adb exec-out screencap -p > "$OUT/checks-6-last-check.png" || true
  if printf '%s' "$NOW" | grep -F 'Check my fics for new chapters' > /dev/null && press 'Check my fics for new chapters'; then
    GONE=
    for _ in $(seq 1 30); do
      adb shell dumpsys jobscheduler > "$OUT/checks-jobs-after.txt" 2>&1 || true
      # (The phone's record of what it has done names the work too: only what is still to do is looked at.)
      if ! grep -F 'JOB #' "$OUT/checks-jobs-after.txt" | grep -F "$APP/.Checks" > /dev/null; then
        GONE=yes
        break
      fi
      sleep 1
    done
    [ -n "$GONE" ] || problem off "turned off, the phone still has the checks to make"
    if notified; then problem off-notice "turned off, the notification is still there"; fi
  else
    problem off-press "the switch for the checks could not be pressed again"
  fi
else
  problem account "Account could not be opened again"
fi
adb logcat -d > "$OUT/checks-logcat.txt" || true
[ "$PROBLEMS" -eq 0 ] || failed checks "$PROBLEMS things about the checks do not hold (above)"
adb shell am force-stop "$APP"
stop_env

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

