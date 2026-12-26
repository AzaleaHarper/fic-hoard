import 'package:fic_hoard/application/updates/check_device.dart';
import 'package:fic_hoard/application/updates/fic_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android as it checks fics for the app: its "job scheduler" and its
/// notifications, through the app's own Android code (`Checks.kt`,
/// `News.kt`).
class DeviceChecks implements CheckDevice {
  new();

  static const _channel = MethodChannel('app.fichoard/checks');

  @override
  Future<void> keep({required bool mobile}) =>
      _channel.invokeMethod<void>('keep', {'mobile': mobile});

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');

  @override
  Future<bool> mayNotify() async =>
      await _channel.invokeMethod<bool>('mayNotify') ?? false;

  @override
  Future<bool> askToNotify() async =>
      await _channel.invokeMethod<bool>('askToNotify') ?? false;

  @override
  Future<void> openNotifySettings() => _channel.invokeMethod<void>('settings');

  @override
  Future<String?> told() => _channel.invokeMethod<String>('told');

  @override
  Future<void> remember(String told, {required String? after}) =>
      _channel.invokeMethod<void>('remember', {'told': told, 'after': after});

  @override
  Future<void> tell({
    required String title,
    required List<String> lines,
    required List<String> fics,
    required String told,
  }) => _channel.invokeMethod<void>('tell', {
    'title': title,
    'lines': lines,
    'fics': fics,
    'told': told,
  });

  @override
  Future<List<String>?> takeTapped() =>
      _channel.invokeListMethod<String>('take');

  void Function()? _onTapped;
  void Function()? _onChecked;

  @override
  void listen({
    required void Function() onTapped,
    required void Function() onChecked,
  }) {
    _onTapped = onTapped;
    _onChecked = onChecked;
  }

  FicCheck? _going;

  /// Makes the checks the phone asks for while the app is open: [make]
  /// makes one, or null where nobody is signed in. The phone is told how
  /// it ended.
  void checkWith(FicCheck? Function() make) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'tapped':
          _onTapped?.call();
        case 'check':
          // (One at a time: the phone has only the one to ask for.)
          final check = _going == null ? make() : null;
          if (check == null) throw MissingPluginException();
          _going = check;
          try {
            return (await check.run()).name;
          } finally {
            _going = null;
            _onChecked?.call();
          }
        case 'cut':
          _going?.cut();
      }
      return null;
    });
  }

  /// Tells the phone how a check made while the app is closed has ended.
  /// Null: it could not be made.
  static Future<void> ended(CheckEnd? how) =>
      _channel.invokeMethod<void>('ended', how?.name);
}

/// Null where the device cannot check fics for a closed app: only Android
/// can.
DeviceChecks? checksHere() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? DeviceChecks()
    : null;
