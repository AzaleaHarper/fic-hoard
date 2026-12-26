import 'package:fic_hoard/application/updates/check_device.dart';

/// A phone that can check fics while the app is closed: what the app asks
/// of it is kept, and a test presses its notifications.
class FakeChecks implements CheckDevice {
  /// Whether the phone checks, and over mobile data too. Null: it does not
  /// check.
  bool? keptOverMobile;

  /// Whether the app may notify now, and what the reader answers when the
  /// phone asks them.
  bool allowed = false;
  bool answers = true;

  /// How often the reader has been asked.
  int asked = 0;
  int settingsOpened = 0;

  List<String>? _tapped;
  void Function()? _onTapped;

  /// The notification naming [fics] is pressed.
  void tap(List<String> fics) {
    _tapped = fics;
    _onTapped?.call();
  }

  @override
  Future<void> keep({required bool mobile}) async => keptOverMobile = mobile;

  @override
  Future<void> stop() async => keptOverMobile = null;

  @override
  Future<bool> mayNotify() async => allowed;

  @override
  Future<bool> askToNotify() async {
    asked++;
    return allowed = answers;
  }

  @override
  Future<void> openNotifySettings() async => settingsOpened++;

  @override
  Future<List<String>?> takeTapped() async {
    final fics = _tapped;
    _tapped = null;
    return fics;
  }

  @override
  void listen(void Function() onTapped) => _onTapped = onTapped;
}
