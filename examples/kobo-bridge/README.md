# Example bridge: Kobo progress through calibre-web

A **bridge** is a small program that tells your Fic Hoard server about
reading that happened somewhere else. It signs in with a **device token**:
a key you make on the Account screen, that can do what you can do in your
own hoard and nothing else, and that you can withdraw at any time without
changing your password.

This example is for people who read fanfiction on a Kobo e-reader and sync
it with [calibre-web](https://github.com/janeczku/calibre-web)'s Kobo sync.
It is one file of Python with no packages to install. Read it, change it,
or use it as the pattern for a bridge of your own ([docs/API.md](../../docs/API.md)).
It calls four API routes: `POST /v1/progress` and `PUT /v1/library` on
every run, `PUT /v1/library/:site/:id/place` for a book with a place inside
a chapter, and `GET /v1/library` only when `FICHOARD_WANTED_CMD` is set.

    Kobo  --sync-->  calibre-web  --kobo_bridge.py-->  Fic Hoard

## What it does

- A fanfiction book you have started on the Kobo is reported with how far
  through it you are. The server turns that into a chapter. Progress only
  ever moves forward, so a late sync cannot undo reading done elsewhere.
- Where you are inside the chapter is sent too (in a copy FanFicFare made,
  each chapter is a file of its own, and the Kobo says how far through
  that file you are), so the app opens the chapter where you stopped.
- A book you have finished is marked finished.
- A book on the Kobo that you have not opened is put on your To read shelf.
  The bridge takes that to be every fic in the calibre library (calibre-web
  sends the whole library to a Kobo unless it has been told to send chosen
  shelves only). If you share the library, the fics someone else fetched
  are hoarded for you too, as not opened; how far they have read is never
  looked at.
- Optionally, the other direction: a fic you hoard in the app, that your
  calibre library does not have, is handed to a command of yours
  (`FICHOARD_WANTED_CMD`) so it can be fetched for the Kobo.

## What you need

- calibre-web with Kobo sync working for your user.
- Each fanfiction book in calibre has a `url` identifier holding the fic's
  address. The FanFicFare calibre plugin and `fanficfare` both set it.
- A metadata file per fic, as written by `fanficfare --json-meta-file`.
  The bridge needs it to know how many chapters your copy has.

## Set it up

1. In Fic Hoard, open **Account**, then **Devices and bridges**. Type a name
   such as "Kobo bridge" and make a token. It is shown once: copy it.
2. Put it in a file only you can read:

       printf '%s\n' 'fh_...' > ~/.config/fichoard-token && chmod 600 ~/.config/fichoard-token

3. Try it without sending anything:

       FICHOARD_URL=https://fichoard.example.org \
       FICHOARD_TOKEN_FILE=~/.config/fichoard-token \
       CALIBRE_WEB_DB=/path/to/calibre-web/app.db \
       CALIBRE_LIBRARY_DB=/path/to/library/metadata.db \
       CALIBRE_WEB_USER=you \
       FANFICFARE_META='/path/to/meta/*.json' \
       python3 kobo_bridge.py --dry

4. Run it on a schedule without `--dry`: hourly from cron or a systemd
   timer is plenty. To report within seconds of a sync instead, have systemd
   start it whenever calibre-web writes its database:

       # kobo-bridge.path
       [Path]
       PathModified=/path/to/calibre-web/app.db
       Unit=kobo-bridge.service

   Keep the hourly run as well, as a safety net.

To withdraw the bridge's access, remove its token on the Account screen.

## Exactly what is sent

To your Fic Hoard server, over the address you give it, and nowhere else:

- which fic (site and fic number), how far through your copy you are,
  how many chapters your copy has, which chapter you are in and how far
  through it, when the Kobo last synced it, and the word "kobo-bridge";
- what describes the fic, so the server knows it without visiting the
  site: title, authors, fandoms, pairings, characters, tags, warnings,
  rating, language, word and chapter counts, the dates it was posted and
  updated, and the author's summary.

Never sent, and never read by the bridge: the fic's text; your Kobo's
serial number or name; your calibre-web password; file names or paths; and
the personal fields FanFicFare can put in its metadata file (whether you
bookmarked or marked the fic on the site, and your bookmark notes).

The token is read from the environment or a file and is never printed. The
log names the fics reported, by their site and number.
