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

# HOW THIS SCRIPT WAITS. No step waits a set time and hopes: each waits for something the app or the
# server shows (words on the screen, the bar under a chapter, what the server holds), and a press is
# followed by a look at what it did, and made again if it did nothing. The pauses below are only the
# gaps between two looks. The one wait by the clock is marked where it is: showing that something
# does NOT happen needs a stretch of time to not happen in.
shot() { adb exec-out screencap -p > "$OUT/$1.png"; echo "screenshot $MODE/$1"; }
# The words on screen, native or inside the web view, as an accessibility service would read them.
# Empty when nothing can be read (a web view does not always expose its text).
screen_text() { { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 && adb shell cat /sdcard/ui.xml | tr '>' '>\n' | grep -o -E '(text|content-desc)="[^"]+"' | cut -d'"' -f2 | tr '\n' '|'; } || true; }
# A failure keeps what was on the screen, as a picture and as the screen reader's own account of it.
fail() { echo "FAIL: $1"; t="$(screen_text)"; echo "on screen: ${t:0:300} ... ${t: -300}"; adb exec-out screencap -p > "$OUT/failed.png" 2>/dev/null || true; adb shell cat /sdcard/ui.xml > "$OUT/failed-screen.xml" 2>/dev/null || true; curl -s -H "authorization: Bearer ${TOKEN:-}" "$API/library" | head -c 600; echo; exit 1; }
# The middle ("x y") of the first thing showing exactly these words that is really on the screen.
# A web view also lists what is scrolled away, with no size, at the top left corner: that is not a
# place to press.
spot() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  { adb shell cat /sdcard/ui.xml | sed 's/>/>\n/g' | grep -F "text=\"$1\"" | grep -o -E 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | tr -c '0-9\n' ' ' | awk '$3 > $1 && $4 > $2 { print int(($1 + $3) / 2), int(($2 + $4) / 2); exit }'; } || true
}
# Tap the middle of whatever shows exactly these words. Fails when nothing on the screen does.
tap_text() {
  local at
  at=$(spot "$1")
  [ -n "$at" ] || return 1
  # shellcheck disable=SC2086
  adb shell input tap $at
}
# On a slow machine the emulator's own launcher can stop answering just after it starts, and Android
# lays an "isn't responding" box over whatever is in front. That is not this app, and it hides this
# app: the box is told to wait, until it is gone.
calm() {
  local n
  for n in $(seq 1 12); do
    screen_text | grep -q "isn't responding" || return 0
    # Told to wait a few times; a launcher that still does not answer is closed, and Android starts it afresh.
    if [ "$n" -le 3 ]; then tap_text 'Wait' || true; else tap_text 'Close app' || tap_text 'Wait' || true; fi
    gone "isn't responding" 5 || true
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
# Wait until these words are no longer on screen.
gone() {
  for _ in $(seq 1 "${2:-10}"); do
    screen_text | grep -q "$1" || return 0
    sleep 1
  done
  return 1
}
# Wait until a command succeeds: `until_ok 20 curl ...`.
until_ok() {
  local tries=$1; shift
  for _ in $(seq 1 "$tries"); do
    "$@" >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}
# Press what shows the first words until the second words are on screen.
press_for() {
  for _ in 1 2 3 4; do
    screen_text | grep -q "$2" && return 0
    tap_text "$1" || true
    appears "$2" 3 && return 0
  done
  return 1
}
# How many fics the reader has hoarded, as the server counts them.
hoarded() { curl -s -H "authorization: Bearer $TOKEN" "$API/library" | node -pe 'try { JSON.parse(require("fs").readFileSync(0, "utf8")).entries.length } catch { -1 }'; }
# Scroll on, as a reader does, until the server says this chapter of this fic has been read.
read_to_the_end() {
  for _ in $(seq 1 20); do
    adb shell input swipe 540 1500 540 400 300
    chapter_is "$1" "$2" 1 && return 0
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
shot 01-setup

# 2. Type the address as a person would and press Go. (The emulator reaches this machine at 10.0.2.2.)
adb shell input tap 540 650
field_ready() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 && adb shell cat /sdcard/ui.xml | tr '>' '>\n' | grep 'EditText' | grep -q 'focused="true"'; }
until_ok 10 field_ready || fail "the address field could not be typed in"
adb shell input text 'http://10.0.2.2:8787'
appears '10.0.2.2:8787' 5 || fail "the address could not be typed into the first-start screen"
adb shell input keyevent 66
# The app either leaves this screen or says that no server answered. A just-started emulator's
# network can take a while to carry anything, and then the app is right to say so: Connect is
# pressed again, as a person would, and the run says that it had to.
left=no
for n in 1 2 3 4; do
  for _ in $(seq 1 30); do
    t=$(screen_text)
    if [ -n "$t" ] && ! grep -q 'Server address' <<<"$t"; then left=yes; break 2; fi
    grep -q 'No Fic Hoard server answered' <<<"$t" && break
    sleep 1
  done
  echo "note: the app got no answer from the server (attempt $n); pressing Connect again"
  tap_text 'Connect' || true
  gone 'No Fic Hoard server answered' 5 || true
done
[ "$left" = yes ] || fail "typing the address and pressing Go did not leave the first-start screen"
# An emulator of an old Android carries the web view that Android shipped with, years older than any
# phone's now. The app must say so, not show an empty page; and there is no more to try on it.
# ("Current WebView package (name, version): (com.android.webview, 58.0.3029.125)")
has=$(adb shell dumpsys webviewupdate | sed -n 's/.*Current WebView package.*, \([0-9][0-9]*\)\..*/\1/p' | head -1 || true)
if [ -n "$has" ] && [ "$has" -lt 105 ]; then
  # The released copy is tried too, and releases before 0.14.0 had no such explanation to show.
  installed=$(adb shell dumpsys package app.fichoard | sed -n 's/.*versionName=\([0-9.]*\).*/\1/p' | head -1)
  if [ "$MODE" != debug ] && [ "$(printf '%s\n0.14.0\n' "$installed" | sort -V | head -1)" != 0.14.0 ]; then
    echo "note: the released app ($installed) is older than the explanation of an old web view; nothing to check on this Android"
    exit 0
  fi
  appears 'Update Android System WebView' 15 || fail "a web view too old for the app (version $has) was not explained"
  screen_text | grep -q "version $has of it" || fail "the explanation did not name the version the phone has"
  shot 02-old-web-view
  echo "PASS: a web view too old for the app (version $has) is explained, with a way to update it"
  exit 0
fi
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
shot 02-sign-in
echo "PASS: the server's sign-in screen is showing"

if [ "$MODE" != debug ]; then exit 0; fi

# 3. Signed in: Home, with the fic seeded above. (Debug builds accept a sign-in from the test.)
adb shell am start -W -n app.fichoard/.MainActivity --es token "$TOKEN"
appears 'Continue at chapter 3' 20 || fail "Home did not show the fic being read"
shot 03-home

# 4. "Share" from a browser on a fic page.
adb shell "am start -W -a android.intent.action.SEND -t text/plain -n app.fichoard/.MainActivity --es android.intent.extra.TEXT 'Look at this https://archiveofourown.org/works/424242/chapters/1'"
until_ok 20 curl -sf -H "authorization: Bearer $TOKEN" "$API/library/ao3/424242" || fail "the shared fic did not reach the library"
appears 'works/424242' 20 || fail "the app did not show the shared fic on its shelf"
shot 04-shared
echo "PASS: the shared fic is in the library"

# 5. Reading in the app: a fic page (chapter 3 of an unhoarded fic), with Fic Hoard's bar under it.
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-work.html' --es pretend 'https://archiveofourown.org/works/1234567/chapters/333'
appears 'Unhoarded: this fic is not in your hoard' 20 || fail "the reader did not say the fic is unhoarded"
shot 05-reader-unhoarded
screen_text | grep -q 'View site page' || fail "the fic did not open in the reader view"
tap_text 'Hoard it' || fail "there was no Hoard it button to press"
chapter_is ao3/1234567 2 || fail "Hoard it did not put the fic in the hoard, read up to the chapter before this one"
echo "PASS: Hoard it adds the fic, read up to the chapter before the one on screen"
# The end of the chapter is below the bottom of the screen: nothing is marked while it stays there.
# BY THE CLOCK, the one place: a chapter counts as read 4 seconds after its end is on screen, so this
# has to outlast that to show it does not happen.
sleep 6
chapter_is ao3/1234567 2 1 || fail "the chapter was marked read before its end had been reached"
echo "PASS: nothing is marked read before the end of the chapter is reached"
# Scroll to the end, as a reader would. A few seconds after it comes into view, the chapter counts as read.
read_to_the_end ao3/1234567 3 || fail "the chapter was not marked read after its end had been on screen"
appears 'Chapter 3 of 3 marked read' 10 || fail "the reader did not say the chapter was marked read"
shot 06-reader-marked
echo "PASS: the chapter is marked read by itself, and the bar says so"
tap_text 'Undo' || fail "there was no Undo to press"
chapter_is ao3/1234567 2 || fail "Undo did not take the chapter back"
echo "PASS: Undo takes it back"

# 5b. The reader view: how the text looks, and the site's own page.
press_for 'Adjust text' 'How the text looks' || fail "Adjust text did not open the settings for the reader view"
shot 06b-text-settings
tap_text 'Dusk' || fail "the settings had no Dusk colours"
tap_text 'Sans' || fail "the settings had no Sans typeface"
tap_text 'Larger text' || tap_text '+' || fail "the settings had no way to make the text larger"
shot 06c-text-dusk-sans
tap_text 'Done' || fail "the settings had no Done"
gone 'How the text looks' || fail "Done did not close the settings"
shot 06d-reader-restyled
press_for 'View site page' 'Use reader view' || fail "there was no way to the site's own page, or no way back from it"
shot 06e-site-page
screen_text | grep -q 'Open in browser' || fail "the site's page had no Open in browser"
press_for 'Use reader view' 'View site page' || fail "the reader view did not come back"
echo "PASS: the reader view can be restyled, left for the site's page, and come back to"

# 5c. "Continue at chapter 3" on Archive of Our Own leads to the fic's chapter list, with the chapter
# named in the address: the site has no address for "chapter 3" itself. The app goes on to the chapter.
# (Leave the reader first, so that what is waited for below can only be the page opened here.)
adb shell input keyevent 4
gone 'View site page' 10 || fail "Back did not leave the reader"
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-navigate.html' --es pretend 'https://archiveofourown.org/works/1234567/navigate#chapter-3'
# The bar speaks of the fic's chapters only once a chapter of it is on screen: the list has none to speak of.
appears 'Hoarded: Reading · chapter 2 of 3' 20 || fail "the chapter did not open from the fic's chapter list"
screen_text | grep -q 'View site page' || fail "the chapter did not open in the reader view from the fic's chapter list"
screen_text | grep -q 'Chapter Index' && fail "the app stayed on the fic's chapter list"
shot 06f-continue-at-chapter
read_to_the_end ao3/1234567 3 || fail "the chapter reached from the chapter list was not read as chapter 3 of the fic"
tap_text 'Undo' || fail "there was no Undo to press after the chapter list"
chapter_is ao3/1234567 2 || fail "Undo did not take the chapter back after the chapter list"
echo "PASS: a chapter list opened for one chapter goes on to that chapter"

# 5d. Stopping part-way through a chapter: the place is remembered, and the chapter opens there next time.
adb shell input keyevent 4
gone 'View site page' 10 || fail "Back did not leave the reader"
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-work.html' --es pretend 'https://archiveofourown.org/works/1234567/chapters/333'
appears 'Hoarded: Reading · chapter 2 of 3' 20 || fail "the chapter did not open to be read part-way"
adb shell input swipe 540 1500 540 1100 300
stopped_in() { curl -s -H "authorization: Bearer $TOKEN" "$API/library/ao3/1234567" | node -e 'const e = JSON.parse(require("fs").readFileSync(0, "utf8")); process.exit(e.place && e.place.chapter === 3 && e.place.fraction > 0.02 && e.lastChapter === 2 ? 0 : 1)'; }
until_ok 20 stopped_in || fail "where the reader stopped inside the chapter was not remembered"
adb shell input keyevent 4
gone 'View site page' 10 || fail "Back did not leave the reader the second time"
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-work.html' --es pretend 'https://archiveofourown.org/works/1234567/chapters/333'
appears 'Back where you stopped' 20 || fail "the chapter did not open where the reader had stopped"
shot 06g-came-back
until_ok 3 stopped_in || fail "coming back to the place changed it, or marked the chapter read"
press_for 'Start chapter again' 'Hoarded: Reading · chapter 2 of 3' || fail "Start chapter again did not go back to the top"
echo "PASS: a chapter left part-way opens where the reader stopped, and can be started again"

# 6. Reading in the app: a listing. Every fic on it is reported, and the bar counts the hoarded ones.
adb shell am start -W -n app.fichoard/.MainActivity --es read 'http://10.0.2.2:8788/ao3-listing.html' --es pretend 'https://archiveofourown.org/tags/Example/works'
appears '0 of the 2 fics on this page are hoarded' 20 || fail "the reader did not count the listing"
shot 07-reader-listing
in_catalogue() { curl -s -H "authorization: Bearer $TOKEN" "$API/discover/search?q=listed" | grep -q '"siteWorkId":"111"'; }
until_ok 10 in_catalogue || fail "the listing's fics did not reach the catalogue"
echo "PASS: a listing is counted and its fics reach the catalogue"
# Either of the page's two "+ Hoard" buttons will do: the web view does not always say where the
# first one is until it has drawn it, and then the one pressed is the second fic's.
had=$(hoarded)
one_more() { [ "$(hoarded)" -gt "$had" ]; }
other=222
if tap_text '+ Hoard'; then
  # One press is not always felt, for the same reason. So: press, look, and press again if not.
  added=no
  for _ in 1 2 3 4; do
    if until_ok 6 one_more; then added=yes; break; fi
    # Pressed again only while the bar still counts none: once it counts one the press was felt.
    if screen_text | grep -q '0 of the 2 fics on this page'; then tap_text '+ Hoard' || true; fi
  done
  [ "$added" = yes ] || until_ok 6 one_more || fail "+ Hoard on a listing did not add the fic"
  [ "$(hoarded)" = "$((had + 1))" ] || fail "+ Hoard on a listing added more than the one fic"
  chapter_is ao3/111 0 1 || other=111
  chapter_is "ao3/$([ "$other" = 222 ] && echo 111 || echo 222)" 0 5 || fail "the fic added from the listing was not put down as not started"
  appears '1 of the 2 fics on this page are hoarded' 10 || fail "the bar did not count the fic just hoarded"
  shot 08-reader-listing-hoarded
  echo "PASS: + Hoard on a listing adds the fic"
else
  echo "note: the web view did not expose its buttons to the test; + Hoard on a listing is covered by the browser suite"
fi
# The rest of the page at once, onto a shelf the reader chooses (how a page of bookmarks is brought in).
{ tap_text 'Hoard the other one' || tap_text 'Hoard all 2'; } || fail "the bar under a listing did not offer to hoard the rest of the page"
appears 'on which shelf' 10 || fail "hoarding the rest of a page did not ask which shelf"
shot 08a-which-shelf
tap_text 'Finished' || fail "the question had no Finished shelf to choose"
on_finished() { curl -s -H "authorization: Bearer $TOKEN" "$API/library/ao3/$other" | grep -q '"status":"finished"'; }
until_ok 15 on_finished || fail "the rest of the listing was not hoarded onto the chosen shelf"
appears '2 of the 2 fics on this page are hoarded' 10 || fail "the bar did not count the whole page as hoarded"
# The sample listing has the site's pager under it: with the page done, the bar leads to the next one.
# (Not pressed: the next page is the real site's.)
appears 'Go to next page' 10 || fail "a listing that goes on did not offer its next page once this one was hoarded"
shot 08a2-next-page
echo "PASS: the rest of a listing is hoarded at once, onto the shelf chosen"
adb shell input keyevent 4   # Back: out of the reader

# 6b. A question from the web app is asked, and its answer is carried back: Unhoard, from a card.
adb shell am start -W -n app.fichoard/.MainActivity
# Whichever screen the app comes back on (the system may have put it away while the reader was in
# front, and then it starts again at Home): wait for a card, open its "Manage", and see that it opened.
appears 'Manage: shelf, chapter, rating, note, unhoard' 20 || fail "there was no card to open"
press_for 'Manage: shelf, chapter, rating, note, unhoard' 'Chapter reached' || fail "a card's Manage did not open"
# The button is at the foot of the open card: scroll to it. (A web view reports places for things
# that are off the screen too, so press, look for the question, and scroll further if it is not there.)
asked=no
for _ in $(seq 1 10); do
  # A card that has shut again (the page redrew) is opened again.
  screen_text | grep -q 'Unhoard' || press_for 'Manage: shelf, chapter, rating, note, unhoard' 'Chapter reached' || true
  at=$(spot 'Unhoard')
  # Pressed only where it can be: on the screen, and clear of the app's own tabs along the bottom.
  if [ -n "$at" ] && [ "${at#* }" -lt 2000 ]; then
    # shellcheck disable=SC2086
    adb shell input tap $at
    if appears 'Unhoard this fic' 2; then asked=yes; break; fi
  else
    adb shell input swipe 540 1500 540 1000 400
  fi
done
[ "$asked" = yes ] || fail "Unhoard did not ask first"
shot 08b-unhoard-asks
before=$(hoarded)
{ tap_text 'Cancel' || tap_text 'CANCEL'; } || fail "the question had no Cancel"
gone 'Unhoard this fic' || fail "Cancel did not close the question"
[ "$(hoarded)" = "$before" ] || fail "Cancel unhoarded the fic anyway"
press_for 'Unhoard' 'Unhoard this fic' || fail "Unhoard did not ask the second time"
{ tap_text 'Yes, go ahead' || tap_text 'YES, GO AHEAD'; } || fail "the question had no way to say yes"
one_fewer() { [ "$(hoarded)" -lt "$before" ]; }
until_ok 15 one_fewer || fail "saying yes did not unhoard the fic"
echo "PASS: Unhoard asks first, Cancel keeps the fic, yes removes it"

# 7. The server goes away: the app says so and offers a way forward.
kill "$SERVER_PID"
adb shell am force-stop app.fichoard
adb shell am start -W -n app.fichoard/.MainActivity
appears 'could not reach your server' 20 || fail "an unreachable server was not explained"
shot 09-server-unreachable
echo "PASS: an unreachable server is explained"
