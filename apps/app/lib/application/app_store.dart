/// The little the app keeps on the device between runs: which server, and
/// the sign-in to it.
abstract interface class AppStore {
  Future<String?> read(StoreKey key);

  /// Keeps [value] under [key]; null forgets it.
  Future<void> write(StoreKey key, String? value);
}

enum StoreKey {
  /// The server's address, as the reader gave it.
  server,

  /// The sign-in token. Kept in the device's secure storage.
  token,

  /// How the reader last had their hoard shown: shelf, filters, order.
  hoardView,

  /// The finished fics the reader chose not to be asked about.
  asked,

  /// The reader's name on Archive of Our Own, typed to make the links to
  /// their lists there. Never sent to the server. It stays on the device
  /// when they sign out.
  ao3Name,

  /// How the reader view's text is set: typeface, size, paper.
  readerLook,

  /// `site` when the reader would rather see a chapter as its site shows
  /// it than in the reader view.
  readerView,

  /// `shown` once the reader view has said, the first time a chapter was
  /// read in it, that touching the page brings the menu.
  menuHint,

  /// Where Browse searches, as the reader last ticked it: `server`, `ao3`,
  /// `ffn`, separated by commas.
  searchIn,

  /// `on` when the reader keeps their Reading shelf downloaded on Wi-Fi.
  keepReading,

  /// What was read in downloaded fics with no connection, not yet told
  /// the server; and what the hoard last said of each downloaded fic.
  outbox,

  /// Where FanFiction.Net lists each fandom's fics, as found in its lists
  /// of fandoms: by the fandom's one name, its page's address (empty when
  /// it has none).
  ffnFandoms,

  /// What each fandom's page on FanFiction.Net offers in its form that is
  /// the fandom's own, as last seen there: by the fandom's one name, its
  /// languages and characters, each with the code its address takes. Of
  /// the fandoms last browsed only.
  ffnChoices,

  /// What is kept for servers this device was disconnected from while
  /// signed in: the sign-in to each, and how its reader had things. Kept
  /// in the device's secure storage.
  signIns;

  /// True for what says who someone is: kept where the device keeps
  /// secrets.
  bool get secret => this == token || this == signIns;
}
