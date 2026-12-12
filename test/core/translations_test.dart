import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _keys(Map<String, dynamic> json, [String prefix = '']) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (value is Map<String, dynamic>)
      ..._keys(value, '$prefix$key.')
    else
      '$prefix$key',
};

Map<String, dynamic> _load(String lang) =>
    jsonDecode(File('assets/translations/$lang.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('Arabic and English translate the same keys', () {
    expect(_keys(_load('ar')), _keys(_load('en')));
  });
}
