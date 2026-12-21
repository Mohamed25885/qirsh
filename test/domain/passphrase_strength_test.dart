import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/passphrase_strength.dart';

void main() {
  for (final (text, strength) in [
    ('', PassphraseStrength.tooShort),
    ('1234567', PassphraseStrength.tooShort),
    ('       a', PassphraseStrength.tooShort),
    ('aaaaaaaaaaaaaaaaaaaaaaaa', PassphraseStrength.tooShort),
    ('koshary1', PassphraseStrength.weak),
    ('كشري وفول', PassphraseStrength.weak),
    ('koshary and 1', PassphraseStrength.strong),
    ('kosharyandfl', PassphraseStrength.fair),
    ('kosharyandfulandtea', PassphraseStrength.strong),
    ('ful with a lot of tahini', PassphraseStrength.veryStrong),
    ('فول بالطحينة كل يوم جمعة', PassphraseStrength.veryStrong),
    ('na na na na na na na na', PassphraseStrength.tooShort),
  ]) {
    test('"$text" is ${strength.name}', () {
      expect(PassphraseStrength.of(text), strength);
    });
  }
}
