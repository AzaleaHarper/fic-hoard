// What the Android app is to the phone: read from its manifest, so that a
// build can never ship without what the app needs there.
@TestOn('vm')
library;

import 'dart:io';

import 'package:fic_hoard/domain/reader/story_site.dart';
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
    expect(
      File('android/app/build.gradle.kts').readAsStringSync(),
      contains('applicationId = "app.fichoard"'),
    );
  });
}
