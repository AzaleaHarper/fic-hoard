/// What other apps share to this one: "Share" on a fic's page, with Fic
/// Hoard chosen from the list.
abstract interface class SharedLinks {
  /// What was shared and has not been taken yet: the text of the share, as
  /// the other app gave it. Given once. Null: nothing.
  Future<String?> take();

  /// Has [onShared] called each time something more is shared while the
  /// app is open; [take] then has it.
  void listen(void Function() onShared);
}
