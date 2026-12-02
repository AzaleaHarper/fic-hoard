#!/usr/bin/env bash
# Run the app in an emulator against a real server, take a screenshot of each screen
# for review, and check what can be checked from outside the app.
# Called by .github/workflows/android.yml inside the emulator runner.
#
#   ci-smoke.sh <apk>                 the debug app: every screen, sharing a fic, reading in the app
#   MODE=release ci-smoke.sh <apk>    a released app: first start, typing the address, sign-in
set -euo pipefail

APK="${1:?path to the apk}"
MODE="${MODE:-debug}"
OUT="apps/android/smoke-out/$MODE"
mkdir -p "$OUT"
API=http://127.0.0.1:8787/v1

HOST=0.0.0.0 PORT=8787 FICHOARD_DB="${RUNNER_TEMP:-/tmp}/smoke-$MODE.db" NODE_OPTIONS=--disable-warning=ExperimentalWarning node apps/server/src/main.ts &
SERVER_PID=$!
# Sample fic pages (invented), for the reader. A debug app can be told to read them as a fic site's.
PAGES="${RUNNER_TEMP:-/tmp}/smoke-pages-$MODE"
rm -rf "$PAGES" && cp -r packages/core/test/fixtures "$PAGES"
# The sample chapter is one word long. The reader view shows the chapter alone, so give it
# enough (invented) text that its end is below the first screenful.
long=$(for i in $(seq 1 12); do printf '<p>Invented paragraph %s of a sample chapter, long enough to wrap across a few lines of a phone screen, so that the end of the chapter is well below the first screenful of it.</p>' "$i"; done)
sed -i "s|<p>placeholder</p>|$long|" "$PAGES/ao3-work.html"
# The same chapter at the address the fic's chapter list gives for it (step 5c).
mkdir -p "$PAGES/works/1234567/chapters/333" && cp "$PAGES/ao3-work.html" "$PAGES/works/1234567/chapters/333/index.html"
python3 -m http.server 8788 --bind 0.0.0.0 --directory "$PAGES" >/dev/null 2>&1 &
PAGES_PID=$!
trap 'kill "$SERVER_PID" "$PAGES_PID" 2>/dev/null || true' EXIT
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
fail() { echo "FAIL: $1"; t="$(screen_text)"; echo "on screen: ${t:0:300} ... ${t: -300}"; curl -s -H "authorization: Bearer ${TOKEN:-}" "$API/library" | head -c 600; echo; exit 1; }
# Tap the middle of whatever shows exactly these words. Fails when nothing does.
tap_text() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  local bounds
  bounds=$(adb shell cat /sdcard/ui.xml | sed 's/>/>\n/g' | grep -F "text=\"$1\"" | grep -o -E 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | grep -o -E '[0-9]+' | tr '\n' ' ') || true
  [ -n "$bounds" ] || return 1
  # shellcheck disable=SC2086
  set -- $bounds
  adb shell input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 ))
}
# On a slow machine the emulator's own launcher can stop answering just after it starts, and Android
# lays an "isn't responding" box over whatever is in front. That is not this app, and it hides this
# app: the box is told to wait, until it is gone.
calm() {
  for _ in $(seq 1 10); do
    screen_text | grep -q "isn't responding" || return 0
    tap_text 'Wait' || true
    sleep 3
  done
}
# Wait until these words are on screen.
appears() {
  for _ in $(seq 1 "${2:-15}"); do
    screen_text | grep -q "$1" && return 0
    calm
    sleep 2
  done
  return 1
}
# Wait until the server says the reader has reached this chapter of this fic.
chapter_is() {
  for _ in $(seq 1 "${3:-20}"); do
    [ "$(curl -s -H "authorization: Bearer $TOKEN" "$API/library/$1" | node -pe 'try { JSON.parse(require("fs").readFileSync(0, "utf8")).lastChapter } catch { "none" }')" = "$2" ] && return 0
    sleep 1
  done
  return 1
}

adb uninstall app.fichoard >/dev/null 2>&1 || true   # a copy signed with another key cannot be replaced in place
adb install "$APK"

# 1. First start: the app asks which server to use.
calm
adb shell am start -W -n app.fichoard/.MainActivity
appears 'Server address' || fail "the first-start screen did not appear"
shot 01-setup 2

# 2. Type the address as a person would and press Go. (The emulator reaches this machine at 10.0.2.2.)
adb shell input tap 540 650
sleep 1
adb shell input text 'http://10.0.2.2:8787'
adb shell input keyevent 66
shot 02-sign-in 15
text="$(screen_text)"
case "$text" in *'Server address'*) fail "typing the address and pressing Go did not leave the first-start screen";; esac
# The web app has to have come up: its sign-in screen, not the app's own "could not reach your server".
# (A web view's text takes a moment to be readable from outside; an app that never shows it fails here.)
up=""
for _ in $(seq 1 15); do
  text="$(screen_text)"
  case "$text" in
    *'Keep track of the fics'*) up=yes; break;;
    *'could not reach your server'*) fail "the app could not show the server's sign-in screen";;
  esac
  sleep 2
done
[ -n "$up" ] || fail "the server's sign-in screen never appeared"
echo "PASS: the server's sign-in screen is showing"

if [ "$MODE" != debug ]; then exit 0; fi

# 3. Signed in: Home, with the fic seeded above. (Debug builds accept a sign-in from the test.)
adb shell am start -W -n app.fichoard/.MainActivity --es token "$TOKEN"
shot 03-home 12

# 4. "Share" from a browser on a fic page.
adb shell "am start -W -a android.intent.action.SEND -t text/plain -n app.fichoard/.MainActivity --es android.intent.extra.TEXT 'Look at this https://archiveofourown.org/works/424242/chapters/1'"
shot 04-shared 12
status=$(curl -s -o /dev/null -w '%{http_code}' -H "authorization: Bearer $TOKEN" "$API/library/ao3/424242")
[ "$status" = 200 ] || fail "the shared fic did not reach the library (HTTP $status)"
echo "PASS: the shared fic is in the library"

# 5. Reading in the app: a fic page (chapter 3 of an unhoarded fic), with Fic Hoard's bar under it.
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-work.html' --es pretend 'https://archiveofourown.org/works/1234567/chapters/333'
shot 05-reader-unhoarded 12
screen_text | grep -q 'Unhoarded: this fic is not in your hoard' || fail "the reader did not say the fic is unhoarded"
screen_text | grep -q 'View site page' || fail "the fic did not open in the reader view"
tap_text 'Hoard it' || fail "there was no Hoard it button to press"
chapter_is ao3/1234567 2 || fail "Hoard it did not put the fic in the hoard, read up to the chapter before this one"
echo "PASS: Hoard it adds the fic, read up to the chapter before the one on screen"
# The end of the chapter is below the bottom of the screen: nothing is marked while it stays there.
sleep 6
chapter_is ao3/1234567 2 1 || fail "the chapter was marked read before its end had been reached"
echo "PASS: nothing is marked read before the end of the chapter is reached"
# Scroll to the end, as a reader would. A few seconds after it comes into view, the chapter counts as read.
for _ in 1 2 3 4 5 6; do adb shell input swipe 540 1500 540 400 300; sleep 1; done
chapter_is ao3/1234567 3 || fail "the chapter was not marked read after its end had been on screen"
shot 06-reader-marked 2
screen_text | grep -q 'Chapter 3 of 3 marked read' || fail "the reader did not say the chapter was marked read"
echo "PASS: the chapter is marked read by itself, and the bar says so"
tap_text 'Undo' || fail "there was no Undo to press"
chapter_is ao3/1234567 2 || fail "Undo did not take the chapter back"
echo "PASS: Undo takes it back"

# 5b. The reader view: how the text looks, and the site's own page.
tap_text 'Adjust text' || fail "there was no Adjust text button over the reader view"
shot 06b-text-settings 2
screen_text | grep -q 'How the text looks' || fail "Adjust text did not open the settings for the reader view"
tap_text 'Dusk' || fail "the settings had no Dusk colours"
tap_text 'Sans' || fail "the settings had no Sans typeface"
tap_text 'Larger text' || tap_text '+' || fail "the settings had no way to make the text larger"
shot 06c-text-dusk-sans 2
tap_text 'Done' || fail "the settings had no Done"
shot 06d-reader-restyled 2
tap_text 'View site page' || fail "there was no way to the site's own page"
shot 06e-site-page 3
screen_text | grep -q 'Use reader view' || fail "the site's page had no way back to the reader view"
screen_text | grep -q 'Open in browser' || fail "the site's page had no Open in browser"
tap_text 'Use reader view' || fail "Use reader view could not be pressed"
sleep 2
screen_text | grep -q 'View site page' || fail "the reader view did not come back"
echo "PASS: the reader view can be restyled, left for the site's page, and come back to"

# 5c. "Continue at chapter 3" on Archive of Our Own leads to the fic's chapter list, with the chapter
# named in the address: the site has no address for "chapter 3" itself. The app goes on to the chapter.
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-navigate.html' --es pretend 'https://archiveofourown.org/works/1234567/navigate#chapter-3'
shot 06f-continue-at-chapter 12
screen_text | grep -q 'View site page' || fail "the chapter did not open in the reader view from the fic's chapter list"
screen_text | grep -q 'Chapter Index' && fail "the app stayed on the fic's chapter list"
for _ in 1 2 3 4 5 6; do adb shell input swipe 540 1500 540 400 300; sleep 1; done
chapter_is ao3/1234567 3 || fail "the chapter reached from the chapter list was not read as chapter 3 of the fic"
tap_text 'Undo' || fail "there was no Undo to press after the chapter list"
chapter_is ao3/1234567 2 || fail "Undo did not take the chapter back after the chapter list"
echo "PASS: a chapter list opened for one chapter goes on to that chapter"

# 6. Reading in the app: a listing. Every fic on it is reported, and the bar counts the hoarded ones.
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-listing.html' --es pretend 'https://archiveofourown.org/tags/Example/works'
shot 07-reader-listing 12
screen_text | grep -q '0 of the 2 fics on this page are hoarded' || fail "the reader did not count the listing"
curl -s -H "authorization: Bearer $TOKEN" "$API/discover/search?q=listed" | grep -q '"siteWorkId":"111"' || fail "the listing's fics did not reach the catalogue"
echo "PASS: a listing is counted and its fics reach the catalogue"
if tap_text '+ Hoard'; then
  # One press is not always felt: the web view tells the test where a button is a moment before the
  # page has drawn it there. Three runs gave three results, so: press, look, and press again if not.
  added=no
  for _ in 1 2 3 4; do
    if chapter_is ao3/111 0 6; then added=yes; break; fi
    tap_text '+ Hoard' || true
  done
  [ "$added" = yes ] || chapter_is ao3/111 0 6 || fail "+ Hoard on a listing did not add the fic"
  shot 08-reader-listing-hoarded 3
  echo "PASS: + Hoard on a listing adds the fic"
else
  echo "note: the web view did not expose its buttons to the test; + Hoard on a listing is covered by the browser suite"
fi
adb shell input keyevent 4   # Back: out of the reader

# 6b. A question from the web app is asked, and its answer is carried back: Unhoard, from a card.
adb shell am start -W -n app.fichoard/.MainActivity
# Whichever screen the app comes back on (the system may have put it away while the reader was in
# front, and then it starts again at Home): wait for a card, open its "Manage", and see that it opened.
appears 'Manage: shelf, chapter, rating, note, unhoard' 20 || fail "there was no card to open"
sleep 3
opened=no
for _ in 1 2 3 4; do
  if screen_text | grep -q 'Chapter reached'; then opened=yes; break; fi
  tap_text 'Manage: shelf, chapter, rating, note, unhoard' || true
  sleep 3
done
[ "$opened" = yes ] || fail "a card's Manage did not open"
# The button is at the foot of the open card: scroll to it. (A web view reports places for things
# that are off the screen too, so press, look for the question, and scroll further if it is not there.)
asked=no
for _ in 1 2 3 4; do
  adb shell input swipe 540 1700 540 900 400; sleep 2
  tap_text 'Unhoard' || true
  sleep 2
  if screen_text | grep -q 'Unhoard this fic'; then asked=yes; break; fi
done
shot 08b-unhoard-asks 3
screen_text | grep -q 'Unhoard this fic' || fail "Unhoard did not ask first"
before=$(curl -s -H "authorization: Bearer $TOKEN" "$API/library" | grep -o '"siteWorkId"' | wc -l)
{ tap_text 'Cancel' || tap_text 'CANCEL'; } || fail "the question had no Cancel"
sleep 2
[ "$(curl -s -H "authorization: Bearer $TOKEN" "$API/library" | grep -o '"siteWorkId"' | wc -l)" = "$before" ] || fail "Cancel unhoarded the fic anyway"
tap_text 'Unhoard' || fail "Unhoard was gone after Cancel"
sleep 2
screen_text | grep -q 'Unhoard this fic' || fail "Unhoard did not ask the second time"
{ tap_text 'Yes, go ahead' || tap_text 'YES, GO AHEAD'; } || fail "the question had no way to say yes"
sleep 4
[ "$(curl -s -H "authorization: Bearer $TOKEN" "$API/library" | grep -o '"siteWorkId"' | wc -l)" -lt "$before" ] || fail "saying yes did not unhoard the fic"
echo "PASS: Unhoard asks first, Cancel keeps the fic, yes removes it"

# 7. The server goes away: the app says so and offers a way forward.
kill "$SERVER_PID"
adb shell am force-stop app.fichoard
adb shell am start -W -n app.fichoard/.MainActivity
shot 09-server-unreachable 15
screen_text | grep -q 'could not reach your server' || fail "an unreachable server was not explained"
echo "PASS: an unreachable server is explained"
