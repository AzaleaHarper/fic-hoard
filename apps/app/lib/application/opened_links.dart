/// Links the reader chose to open with this app instead of a browser: a
/// link to a fic's page pressed somewhere, with Fic Hoard chosen for it.
abstract interface class OpenedLinks {
  /// The link that was opened and has not been taken yet, as the device
  /// gave it. Given once. Null: none.
  Future<String?> take();

  /// Has [onOpened] called each time another link is opened while the app
  /// is open; [take] then has it.
  void listen(void Function() onOpened);

  /// Puts the app behind the one the link was opened from: where the
  /// reader was before, and where they expect to be when they are done
  /// with what the link opened.
  Future<void> goBack();
}
