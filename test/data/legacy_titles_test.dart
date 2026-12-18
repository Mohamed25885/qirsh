import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/entry.dart';

// The v11 migration's English names are a frozen copy of en.json (ADR 0027).
// This stops the two drifting apart.
void main() {
  final en =
      jsonDecode(File('assets/translations/en.json').readAsStringSync())
          as Map<String, dynamic>;

  test('legacyCategoryTitles match the built-in names in en.json', () {
    final names = (en['categoryName'] as Map).cast<String, String>();
    expect(legacyCategoryTitles, names);
    expect(builtInCategories.toSet(), legacyCategoryTitles.keys.toSet());
  });

  test('legacyTypeTitles match the kind names in en.json', () {
    final kinds = (en['kind'] as Map).cast<String, String>();
    for (final t in EntryType.values) {
      expect(legacyTypeTitles[t], kinds[t.name], reason: t.name);
    }
  });
}
