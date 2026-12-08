import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/models/language_codes.dart';

Map<String, String> _load(String code) {
  final String text = File('lib/l10n/app_$code.arb').readAsStringSync();
  final Map<String, dynamic> raw = jsonDecode(text) as Map<String, dynamic>;
  return <String, String>{
    for (final MapEntry<String, dynamic> e in raw.entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };
}

final RegExp _placeholder = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)(?:,|\})');

Set<String> _names(String message) =>
    _placeholder.allMatches(message).map((RegExpMatch m) => m.group(1)!).toSet();

void main() {
  final Map<String, String> english = _load('en');

  group('every language file matches English', () {
    for (final String code in LanguageCodes.all.where((String c) => c != 'en')) {
      test(code, () {
        final Map<String, String> other = _load(code);
        expect(other.keys.toSet(), english.keys.toSet(), reason: 'same keys as English');
        for (final MapEntry<String, String> e in english.entries) {
          final String translated = other[e.key]!;
          expect(translated.trim(), isNotEmpty, reason: '${e.key} is empty');
          expect(_names(translated), _names(e.value), reason: '${e.key} placeholders');
          expect(translated.contains('plural,'), e.value.contains('plural,'),
              reason: '${e.key} plural form');
        }
      });
    }
  });
}
