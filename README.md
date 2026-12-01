# Fic Hoard

<img src="assets/icon-128.png" alt="Fic Hoard icon: a dragon asleep on a stack of books" width="96">

A reading tracker for fanfiction: where you are in every story on every site,
alerts when stories update or finish, recommendations, and reading stats.
Free, donation-funded, open source. Stores metadata and links only, never
story text.

Status: early. Built so far: the site adapters for Archive of Our Own and
FanFiction.net; the server (accounts, library, the progress API, the shared
catalogue, update lists); and the web app (Home with what is new and what to continue, a searchable
library with shelves, filters and sorting, add by link or from a phone's
share sheet, device tokens, export, account deletion). Not
built yet: the browser extension, the Android app, and the server's own
update checks.

See [docs/DESIGN.md](docs/DESIGN.md), [docs/API.md](docs/API.md) and [docs/UX.md](docs/UX.md).

## Develop

Needs Node 22.18 or newer.

    npm install
    npm test
    npm run typecheck
    npm run test:ui       # the UI and UX check; see docs/RELEASING.md
    npm run server        # web app + API on http://127.0.0.1:8787, data in ./fic-hoard.db

Or with Docker: `docker build -t fic-hoard . && docker run -p 8787:8787 -v fic-hoard-data:/data fic-hoard`.

Settings (environment variables): `PORT`, `HOST`, `FICHOARD_DB`, `SIGNUP`
(`open`, `invite` or `closed`), `FICHOARD_CONTACT` (shown on the privacy page),
`TRUST_PROXY=1` behind a reverse proxy. Invite codes:
`node apps/server/src/invite.ts 3 "for friends"`.

The server uses Node's built-in SQLite, which prints an "experimental"
warning on Node 22.

## Licence

AGPL-3.0. See [LICENSE](LICENSE).
