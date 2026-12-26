/// What a phone that can check the reader's fics while the app is closed
/// does for it. (A browser cannot.)
abstract interface class CheckDevice {
  /// Has the phone check from now on, about once a day at a moment it
  /// chooses, after a restart too: on a connection that costs nothing, or
  /// on any with [mobile]. Said again, it changes nothing but that.
  Future<void> keep({required bool mobile});

  /// Has it check no more.
  Future<void> stop();

  /// Whether the app may show a notification on this phone.
  Future<bool> mayNotify();

  /// Has the phone ask the reader whether it may, where it asks at all;
  /// says whether it may now.
  Future<bool> askToNotify();

  /// Opens the phone's own settings for the app's notifications.
  Future<void> openNotifySettings();

  /// The fics of the notification that was pressed (`site:id`), and has
  /// not been taken yet. Given once. Null: none was.
  Future<List<String>?> takeTapped();

  /// Has [onTapped] called each time one is pressed while the app is
  /// open; [takeTapped] then has it.
  void listen(void Function() onTapped);
}
