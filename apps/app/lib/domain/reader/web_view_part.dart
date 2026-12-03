/// The part of an Android phone that shows a web page inside an app
/// ("Android System WebView"; on some phones, the browser itself). It has
/// a version of its own and is updated apart from Android, from the
/// phone's store: a phone can have an old one.
class WebViewPart {
  const new({required this.package, required this.version});

  /// The oldest a fic site's page is read with. An older one does not run
  /// what reads the page, and nothing would ever come of opening a fic.
  static const oldest = 105;

  /// What the phone's store knows it by.
  final String package;

  /// Its version, as far as it counts ("124"). 0: the phone does not say.
  final int version;

  /// True where the part is the phone's Chrome: on Android 7 to 9 the
  /// browser is what shows a page inside an app (unless it is switched
  /// off), and it is Chrome that is updated, under that name.
  bool get isChrome =>
      package == 'com.android.chrome' || package.startsWith('com.chrome.');

  /// True where a fic cannot be read with it. (One that does not say its
  /// version is tried.)
  bool get tooOld => version > 0 && version < oldest;
}
