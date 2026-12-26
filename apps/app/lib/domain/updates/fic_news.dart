/// What a check found new about one fic.
typedef FicNews = ({
  /// The fic, as the hoard names it: `site:id`.
  String key,
  String title,

  /// How many chapters have come. None: only [complete] is new.
  int chapters,

  /// Whether it has been completed since.
  bool complete,
});
