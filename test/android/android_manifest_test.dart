import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The manifest is configuration, not code, but two of its lines carry
/// product promises: photos and progress never leave the phone, and the
/// voice guidance works on Android 11+.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final application = RegExp(r'<application\b[^>]*>')
      .firstMatch(manifest)!
      .group(0)!;

  test('application opts out of Android backup', () {
    expect(application, contains('android:allowBackup="false"'));
    expect(application, contains('android:fullBackupContent="false"'));
    expect(
      application,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('data extraction rules exclude everything from cloud and transfer', () {
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = RegExp(
        '<$section\\b[^>]*>(.*?)</$section>',
        dotAll: true,
      ).firstMatch(rules)?.group(1);
      expect(body, isNotNull, reason: section);
      for (final domain in [
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
      ]) {
        expect(
          body,
          contains('<exclude domain="$domain" path="."'),
          reason: '$section must exclude $domain',
        );
      }
    }
  });

  test('declares the text-to-speech query needed on Android 11+', () {
    final queries = RegExp(
      r'<queries>(.*?)</queries>',
      dotAll: true,
    ).firstMatch(manifest)!.group(1)!;
    expect(
      queries,
      contains('<action android:name="android.intent.action.TTS_SERVICE"'),
    );
  });
}
