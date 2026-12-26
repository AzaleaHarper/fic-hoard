// What the Android app is to the phone: read from its manifest, so that a
// build can never ship without what the app needs there.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final activity = RegExp(
    r'<activity\b.*?</activity>',
    dotAll: true,
  ).firstMatch(manifest)!.group(0)!;

  test('the app may reach its server, in every build and not only debug', () {
    expect(
      manifest,
      contains(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
    );
  });

  test('a server at home without TLS can be used', () {
    expect(manifest, contains('android:usesCleartextTraffic="true"'));
  });

  test('the sign-in does not travel in a backup or to a new phone', () {
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final part in ['cloud-backup', 'device-transfer']) {
      final kept = RegExp(
        '<$part>(.*?)</$part>',
        dotAll: true,
      ).firstMatch(rules)!.group(1)!;
      for (final domain in ['root', 'file', 'database', 'sharedpref']) {
        expect(kept, contains('<exclude domain="$domain" />'), reason: part);
      }
    }
  });

  test('the app is in the "Share" list for text, under its own words, and a '
      'share comes to the app already open', () {
    expect(activity, contains('android:launchMode="singleTask"'));
    final share = RegExp(
      '<intent-filter android:label="@string/share_label">(.*?)</intent-filter>',
      dotAll: true,
    ).firstMatch(activity)!.group(1)!;
    expect(share, contains('android.intent.action.SEND'));
    expect(share, contains('android.intent.category.DEFAULT'));
    expect(share, contains('android:mimeType="text/plain"'));
    expect(
      File('android/app/src/main/res/values/strings.xml').readAsStringSync(),
      contains('<string name="share_label">Add to Fic Hoard</string>'),
    );
  });

  test('the app can be chosen to open a link to a fic site’s page, under '
      'its own words: protected pages of the sites the reader opens, and '
      'no others', () {
    final read = RegExp(
      '<intent-filter android:label="@string/read_label">(.*?)</intent-filter>',
      dotAll: true,
    ).firstMatch(activity)!.group(1)!;
    expect(read, contains('android.intent.action.VIEW'));
    expect(read, contains('android.intent.category.DEFAULT'));
    expect(read, contains('android.intent.category.BROWSABLE'));
    expect(
      RegExp('android:scheme="([^"]*)"').allMatches(read).map((m) => m[1]),
      ['https'],
    );
    final hosts = RegExp('android:host="([^"]*)"')
        .allMatches(read)
        .map((m) => m[1]!)
        .toList();
    expect(hosts, [
      'archiveofourown.org',
      'www.fanfiction.net',
      'm.fanfiction.net',
    ]);
    expect(storyHosts, containsAll(hosts));
    expect(
      File('android/app/src/main/res/values/strings.xml').readAsStringSync(),
      contains('<string name="read_label">Read with Fic Hoard</string>'),
    );
  });

  test('such a link is the app’s own to take: Flutter does not go to it as '
      'if it were one of the app’s screens', () {
    expect(
      activity.replaceAll(RegExp(r'\s+'), ' '),
      contains(
        '<meta-data android:name="flutter_deeplinking_enabled" '
        'android:value="false" />',
      ),
    );
  });

  test('the app may ask which browser the phone has', () {
    final queries = RegExp(
      '<queries>(.*?)</queries>',
      dotAll: true,
    ).firstMatch(manifest)!.group(1)!;
    expect(
      queries.replaceAll(RegExp(r'\s+'), ''),
      contains(
        '<intent>'
        '<actionandroid:name="android.intent.action.VIEW"/>'
        '<categoryandroid:name="android.intent.category.BROWSABLE"/>'
        '<dataandroid:scheme="https"/>'
        '</intent>',
      ),
    );
  });

  test('it is the app it has always been to the phone: updates in place', () {
    final build = File('android/app/build.gradle.kts').readAsStringSync();
    expect(build, contains('applicationId = "app.fichoard"'));
    // Signed with the key it has always been signed with, where the build
    // is given it; a phone refuses an update signed with another.
    for (final given in [
      'ANDROID_KEYSTORE_FILE',
      'ANDROID_KEYSTORE_PASSWORD',
      'ANDROID_KEY_ALIAS',
      'ANDROID_KEY_PASSWORD',
    ]) {
      expect(build, contains('System.getenv("$given")'), reason: given);
    }
    expect(
      build,
      contains(
        'signingConfigs.getByName(if (keystore != null) "release" else '
        '"debug")',
      ),
    );
    // On the phones it has always run on.
    expect(build, contains('minSdk = maxOf(26, flutter.minSdkVersion)'));
  });

  test('its version is the repository’s, and its number to the phone '
      'follows the rule it always has: it never goes down', () {
    final repository =
        (jsonDecode(File('../../package.json').readAsStringSync())
                as Map<String, dynamic>)['version']
            as String;
    final [major, minor, patch] = repository.split('.').map(int.parse).toList();
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains(
        '\nversion: $repository+${major * 10000 + minor * 100 + patch}\n',
      ),
    );
    final build = File('android/app/build.gradle.kts').readAsStringSync();
    expect(build, contains('versionCode = flutter.versionCode'));
    expect(build, contains('versionName = flutter.versionName'));
  });

  test('the Gradle it is built with is fetched against its checksum: what '
      'comes from that address is that Gradle, or the build stops', () {
    final wrapper = File('android/gradle/wrapper/gradle-wrapper.properties')
        .readAsStringSync();
    String? named(String key) =>
        RegExp('^$key=(.*)\$', multiLine: true).firstMatch(wrapper)?.group(1);

    expect(
      named('distributionUrl'),
      matches(
        RegExp(
          r'^https\\://services\.gradle\.org/distributions/gradle-[\d.]+-all\.zip$',
        ),
      ),
    );
    expect(
      named('distributionSha256Sum'),
      matches(RegExp(r'^[0-9a-f]{64}$')),
      reason: 'the SHA-256 of that file, as Gradle publishes it beside it',
    );
  });

  test('its icon is its own, on its own colour', () {
    const res = 'android/app/src/main/res';
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
    final icon = File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    expect(icon, contains('@color/ic_launcher_background'));
    expect(icon, contains('@drawable/ic_launcher_foreground'));
    // The picture is the one the app before this one had, to the byte.
    expect(
      File('$res/drawable-xxxhdpi/ic_launcher_foreground.png')
          .readAsBytesSync(),
      File(
        '../android/app/src/main/res/drawable-xxxhdpi/'
        'ic_launcher_foreground.png',
      ).readAsBytesSync(),
    );
    // And no other picture stands in for it anywhere.
    expect(
      Directory(res)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('ic_launcher.png')),
      isEmpty,
    );
  });

  test('it opens in its own colour, and the phone’s bars are that colour, '
      'in the light and in the dark', () {
    const res = 'android/app/src/main/res';
    for (final folder in ['values', 'values-night']) {
      final styles = File('$res/$folder/styles.xml').readAsStringSync();
      for (final theme in ['LaunchTheme', 'NormalTheme']) {
        final items = RegExp(
          '<style name="$theme"[^>]*>(.*?)</style>',
          dotAll: true,
        ).firstMatch(styles)!.group(1)!;
        for (final item in [
          '<item name="android:statusBarColor">@color/brand</item>',
          '<item name="android:navigationBarColor">@color/brand</item>',
          '<item name="android:windowLightStatusBar">false</item>',
        ]) {
          expect(items, contains(item), reason: '$folder $theme');
        }
        expect(
          items,
          contains(
            theme == 'LaunchTheme'
                ? '@drawable/launch_background'
                : '<item name="android:windowBackground">@color/brand</item>',
          ),
          reason: '$folder $theme',
        );
      }
    }
    expect(
      File('$res/values/styles.xml').readAsStringSync(),
      contains('<color name="brand">#2A1F45</color>'),
    );
    for (final folder in ['drawable', 'drawable-v21']) {
      expect(
        File('$res/$folder/launch_background.xml').readAsStringSync(),
        contains('<item android:drawable="@color/brand" />'),
        reason: folder,
      );
    }
  });

  test('turning the phone, or a keyboard or a pointer joining it, does not '
      'start the app again', () {
    final changes = RegExp('android:configChanges="([^"]*)"')
        .firstMatch(activity)!
        .group(1)!
        .split('|');
    expect(
      changes,
      containsAll([
        'orientation',
        'screenSize',
        'smallestScreenSize',
        'screenLayout',
        'density',
        'keyboard',
        'keyboardHidden',
        'navigation',
        'uiMode',
      ]),
    );
  });

  test('only the phone itself can have a check made, it goes on after a '
      'restart, and the reader is asked about notifications', () {
    final service = RegExp(
      r'<service\s[^>]*?android:name="\.Checks"[^>]*?/>',
      dotAll: true,
    ).firstMatch(manifest)!.group(0)!;
    expect(
      service,
      contains('android:permission="android.permission.BIND_JOB_SERVICE"'),
    );
    for (final asked in ['POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED']) {
      expect(
        manifest,
        contains(
          '<uses-permission android:name="android.permission.$asked" />',
        ),
      );
    }
  });

  test('a check is started by the name it has here, and says nothing on a '
      'locked phone', () {
    String kotlin(String file) =>
        File('android/app/src/main/kotlin/app/fichoard/$file.kt')
            .readAsStringSync();
    expect(kotlin('Checks'), contains('"checkWhileClosed"'));
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains(
        "@pragma('vm:entry-point')\nFuture<void> checkWhileClosed() async {",
      ),
    );
    expect(
      kotlin('News'),
      contains('.setVisibility(Notification.VISIBILITY_SECRET)'),
    );
  });

  test("the notification has the Hoard tab's mark, on the green of what is "
      'chosen', () {
    String main(String file) =>
        File('android/app/src/main/$file').readAsStringSync();
    final green = HoardColors.light.chosen
        .toARGB32()
        .toRadixString(16)
        .substring(2)
        .toUpperCase();
    expect(
      main('res/values/styles.xml'),
      contains('<color name="chosen">#$green</color>'),
    );
    final notice = main('kotlin/app/fichoard/News.kt');
    expect(notice, contains('.setSmallIcon(R.drawable.ic_notice)'));
    expect(notice, contains('.setColor(context.getColor(R.color.chosen))'));
    // (Icons.local_library, as Material draws it.)
    expect(
      main('res/drawable/ic_notice.xml'),
      contains(
        'android:pathData="M12,11.55C9.64,9.35 6.48,8 3,8v11c3.48,0 '
        '6.64,1.35 9,3.55 2.36,-2.19 5.52,-3.55 9,-3.55V8c-3.48,0 -6.64,1.35 '
        '-9,3.55zM12,8c1.66,0 3,-1.34 3,-3s-1.34,-3 -3,-3 -3,1.34 '
        '-3,3 1.34,3 3,3z"',
      ),
    );
  });
}
