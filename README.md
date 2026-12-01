# Fic Hoard

<img src="assets/icon-128.png" alt="Fic Hoard icon: a dragon asleep on a stack of books" width="96">

A reading tracker for fanfiction: where you are in every story on every site,
alerts when stories update or finish, recommendations, and reading stats.
Free, donation-funded, open source. Stores metadata and links only, never
story text.

Status: version 0.5. The server, the web app (with recommendations and
catalogue search) and the browser script work and can be self-hosted; see
[CHANGELOG.md](CHANGELOG.md) for what is in and what is not yet (the browser
extension, reading inside the Android app, stats).

See [docs/DESIGN.md](docs/DESIGN.md), [docs/API.md](docs/API.md) and [docs/UX.md](docs/UX.md).

## Install the Android app

Add `https://github.com/AzaleaHarper/fic-hoard` in
[Obtainium](https://github.com/ImranR98/Obtainium), or download
`fic-hoard-<version>.apk` from the latest release. On first start, enter the
address of your Fic Hoard server.

## Develop

Needs Node 22.18 or newer.

    npm install
    npm test
    npm run typecheck
    npm run build         # the browser script -> packages/content/dist/fic-hoard.user.js
    npm run test:ui       # the UI and UX check; see docs/RELEASING.md
    npm run server        # web app + API on http://127.0.0.1:8787, data in ./fic-hoard.db

Or with Docker: `docker build -t fic-hoard . && docker run -p 8787:8787 -v fic-hoard-data:/data fic-hoard`.

Settings (environment variables): `PORT`, `HOST`, `FICHOARD_DB`, `SIGNUP`
(`open`, `invite` or `closed`), `FICHOARD_CONTACT` (shown on the privacy page),
`TRUST_PROXY=1` behind a reverse proxy, `FICHOARD_ADMINS` (usernames who run
the server: unlimited invites and the People screen),
`FICHOARD_INVITES_PER_USER` (invites everyone else may make; default 0). Invite codes from the command line:
`node apps/server/src/invite.ts 3 "for friends"`.

The server uses Node's built-in SQLite, which prints an "experimental"
warning on Node 22.

## Licence

AGPL-3.0. See [LICENSE](LICENSE).
