/// What a phone that can check the reader's fics while the app is closed
/// does for it. (A browser cannot.)
abstract interface class CheckDevice {
  /// Has the phone check from now on, about once a day at a moment it
  /// chooses, after a restart too: on a connection that costs nothing, or
  /// on any with [mobile]. Said again, it changes nothing but that.
  Future<void> keep({required bool mobile});

  /// Has it check no more, and forgets what was told.
  Future<void> stop();

  /// Whether the app may show a notification on this phone.
  Future<bool> mayNotify();

  /// Has the phone ask the reader whether it may, where it asks at all;
  /// says whether it may now.
  Future<bool> askToNotify();

  /// Opens the phone's own settings for the app's notifications.
  Future<void> openNotifySettings();

  /// What the reader has been told of so far, as [remember] or [tell] kept
  /// it. Null: nothing has been kept since checking was turned on.
  Future<String?> told();

  /// Keeps [told], where what is kept is still [after]: a check and the
  /// open app never undo what the other has just kept.
  Future<void> remember(String told, {required String? after});

  /// Shows the notification (in place of the last one, if it is still
  /// there) and keeps [told] in one go: neither is done without the other
  /// where the check is cut off. Where the app may not notify, [told] is
  /// kept all the same: the news is on Home.
  Future<void> tell({
    required String title,
    required List<String> lines,
    required List<String> fics,
    required String told,
  });

  /// The fics of the notification that was pressed (`site:id`), and has
  /// not been taken yet. Given once. Null: none was.
  Future<List<String>?> takeTapped();

  /// Has [onTapped] called each time one is pressed while the app is
  /// open ([takeTapped] then has it), and [onChecked] each time a check
  /// made by the open app has ended.
  void listen({
    required void Function() onTapped,
    required void Function() onChecked,
  });
}
