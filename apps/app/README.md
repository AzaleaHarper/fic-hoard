# The Fic Hoard app

One Flutter codebase for Android and the browser.

## How the code is laid out

Domain-driven, in four layers. Each knows only the ones above it in this list:

| Layer | What is in it | May use |
| --- | --- | --- |
| `lib/domain` | What the app is about, in plain Dart: a fic (`work`), a reader's hoard (`hoard`), the catalogue and what steers suggestions (`discover`), an account (`account`). Each part also says what it needs of a server, as a repository interface, without saying how. | Itself only. No Flutter, no network, no storage. |
| `lib/application` | What a reader can do and what is so right now: the session, the hoard, discover, the account. Each takes only the repositories it needs. Also the ports for what the device must provide (a store, files). | The domain. |
| `lib/infrastructure` | How: the server over HTTP (`ApiClient` fulfils every repository), the device's storage, its files, the browser. | The domain and the application's ports. |
| `lib/presentation` | The screens. | The application and the domain. Never the infrastructure. |

`lib/main.dart` and `lib/app.dart` put the four together.

Inside the domain, `hoard` is built on `work`, and `discover` on `work` and `hoard`; `account` stands alone.

These rules are a test (`test/architecture_test.dart`): an import that breaks one fails the build. Tests follow the same layout under `test/`.

## Working on it

```sh
bash tool/generate.sh   # generated code (models, translations)
bash tool/check.sh      # format, analyze, every test; the logic tests also run in a browser
```

See [docs/TESTING.md](../../docs/TESTING.md) for what is tested and where.
