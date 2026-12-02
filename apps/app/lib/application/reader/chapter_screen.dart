/// The reader view, as whoever keeps the reader's place sees it: how far
/// through the chapter it is, and the way to take it somewhere.
abstract interface class ChapterScreen {
  /// True once the chapter is laid out: before that there is no place to
  /// tell.
  bool get ready;

  /// How far through the chapter the view is scrolled, 0 to 1. Null until
  /// it is [ready].
  double? get through;

  /// True when the end of the chapter's text is on screen.
  bool get atEnd;

  /// Scrolls to [fraction] of the way through.
  void goTo(double fraction);
}
