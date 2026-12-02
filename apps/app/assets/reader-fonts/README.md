# The reader view's typefaces

Each folder is one typeface, with its licence beside it: all of them are
under the SIL Open Font License 1.1, which lets them be used, bundled and
passed on, so long as the licence goes with them and they are not sold on
their own. The files are exactly as their makers published them (nothing
renamed, subset or converted), and `SHA256SUMS` says so: a test checks it.

| Folder | Typeface | From |
|---|---|---|
| `atkinson-hyperlegible-next` | Atkinson Hyperlegible Next | google/fonts `ofl/atkinsonhyperlegiblenext` |
| `atkinson-hyperlegible-mono` | Atkinson Hyperlegible Mono | google/fonts `ofl/atkinsonhyperlegiblemono` |
| `inter` | Inter | google/fonts `ofl/inter` |
| `libre-baskerville` | Libre Baskerville | google/fonts `ofl/librebaskerville` |
| `literata` | Literata | google/fonts `ofl/literata` |
| `lora` | Lora | google/fonts `ofl/lora` |
| `opendyslexic` | OpenDyslexic | antijingoist/opendyslexic `compiled` |

Fetched from github.com/google/fonts at `659809eda7ec80537c26fcc286990c183a71dab0` and
github.com/antijingoist/opendyslexic at its release `v0.91.12`
(`449a41bbc25f7363c540ad112dfcef2f7b340c0a`). The files on that project's
main branch are a build in progress, whose italic does not say it is one.

To add one: its folder here, a line in `pubspec.yaml`, an entry in
`ReaderFont` (`lib/domain/reader/text_look.dart`) and its files in
`lib/presentation/reader/reader_fonts.dart`; then `sha256sum` the folder
into `SHA256SUMS`. The tests say what is missing.
