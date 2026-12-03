import 'package:flutter/services.dart';

const _files = MethodChannel('app.fichoard/files');

/// The app's own folder on the phone, which nothing else on it can read
/// (the app's Android code, `MainActivity.kt`). Null: it could not be
/// told.
Future<String?> appFolderHere() async {
  try {
    return await _files.invokeMethod<String>('home');
  } on PlatformException {
    return null;
  }
}

/// Whether the phone is on a connection now.
Future<bool> onlineHere() async {
  try {
    return await _files.invokeMethod<bool>('online') ?? true;
  } on PlatformException {
    // (Not known: taken as on, so that a fic opens on its site as ever.)
    return true;
  }
}

/// Whether the phone is on a connection that costs nothing to use: Wi-Fi,
/// as a rule.
Future<bool> unmeteredHere() async {
  try {
    return await _files.invokeMethod<bool>('unmetered') ?? false;
  } on PlatformException {
    return false;
  }
}

/// Saves [bytes] as a file called [name], of the kind [type], where the
/// reader chooses (the phone's own "save to" screen). False: they chose
/// not to.
Future<bool> saveBytesHere({
  required String name,
  required List<int> bytes,
  required String type,
}) async =>
    await _files.invokeMethod<bool>('save', {
      'name': name,
      'bytes': Uint8List.fromList(bytes),
      'type': type,
    }) ??
    false;
