import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// shortcut: only string literals are scanned (tr('key'), context.tr('key'));
// a key built at run time is not seen. Upgrade if one is ever needed.
final _usage = RegExp(r'''\btr\(\s*['"]([A-Za-z0-9_.]+)['"]''');

Set<String> _flat(Map<String, dynamic> json, [String prefix = '']) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (value is Map<String, dynamic>)
      ..._flat(value, '$prefix$key.')
    else
      '$prefix$key',
};

Set<String> _keys(String lang) => _flat(
  jsonDecode(File('assets/translations/$lang.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('every tr("key") literal in lib/ exists in en.json and ar.json', () {
    final en = _keys('en');
    final ar = _keys('ar');
    final missing = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final m in _usage.allMatches(file.readAsStringSync())) {
        final key = m.group(1)!;
        if (!en.contains(key)) missing.add('${file.path}: $key (en)');
        if (!ar.contains(key)) missing.add('${file.path}: $key (ar)');
      }
    }
    expect(missing, isEmpty);
  });
}
