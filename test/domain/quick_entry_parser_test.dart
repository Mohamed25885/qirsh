import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/number_marks.dart';
import 'package:qirsh/domain/quick_entry_parser.dart';

// The parser is deterministic rules, not a model (ADR 0021): the same line
// always gives the same answer, and a line it can't read gives null.

final today = CalendarDay(2026, 12, 12);

const visa = ParserAccount(
  id: 'visa',
  currency: 'EGP',
  names: ['visa'],
  last4s: ['4521'],
);
const wise = ParserAccount(
  id: 'wise',
  currency: 'USD',
  names: ['wise'],
  last4s: ['9999'],
);
const cib = ParserAccount(id: 'cib', currency: 'EGP', names: ['cib bank']);

QuickEntryContext context({
  String currency = 'EGP',
  List<ParserAccount> accounts = const [visa, wise, cib],
  Map<String, String> learned = const {},
  Set<String>? shorthand,
  NumberMarks marks = NumberMarks.standard,
}) => QuickEntryContext(
  defaultCurrency: currency,
  today: today,
  accounts: accounts,
  categoryIds: {
    for (final k in [...quickEntryKeywords.keys, 'other']) k: k,
  },
  learned: learned,
  thousandsShorthand: shorthand ?? const {'VND', 'IDR'},
  marks: marks,
);

final parser = RuleQuickEntryParser();

/// What a line should read as; unset fields are the defaults.
typedef Want = ({
  Money amount,
  String? account,
  String category,
  CalendarDay date,
  String? keyword,
});

Want want(
  int minor,
  String currency, {
  String? account,
  String category = 'other',
  CalendarDay? date,
  String? keyword,
}) => (
  amount: Money(minor, currency),
  account: account,
  category: category,
  date: date ?? today,
  keyword: keyword,
);

void main() {
  final cases = <(String, QuickEntryContext, Want?)>[
    // Amounts, and what the words say.
    (
      '12.5 coffee',
      context(),
      want(1250, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      'coffee 12.5',
      context(),
      want(1250, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      '85 coffee cash',
      context(),
      want(8500, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      'Coffee 12.5 CASH',
      context(),
      want(1250, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      '  12.5   coffee,  ',
      context(),
      want(1250, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    ('40', context(), want(4000, 'EGP')),
    (
      '1,000.50 hotel',
      context(),
      want(100050, 'EGP', category: 'lodging', keyword: 'hotel'),
    ),
    ('40 zzz', context(), want(4000, 'EGP', keyword: 'zzz')),
    (
      '40 taxi to airport',
      context(),
      want(4000, 'EGP', category: 'transport', keyword: 'taxi'),
    ),
    (
      '40 groceries',
      context(),
      want(4000, 'EGP', category: 'groceries', keyword: 'groceries'),
    ),
    (
      '300 pharmacy',
      context(),
      want(30000, 'EGP', category: 'health', keyword: 'pharmacy'),
    ),
    (
      '90 cinema',
      context(),
      want(9000, 'EGP', category: 'entertainment', keyword: 'cinema'),
    ),
    (
      '25 atm fee',
      context(),
      want(2500, 'EGP', category: 'fees', keyword: 'atm'),
    ),
    (
      '60 gift',
      context(),
      want(6000, 'EGP', category: 'gifts', keyword: 'gift'),
    ),
    (
      '200 shoes',
      context(),
      want(20000, 'EGP', category: 'shopping', keyword: 'shoes'),
    ),
    (
      '500 electricity',
      context(),
      want(50000, 'EGP', category: 'bills_utilities', keyword: 'electricity'),
    ),
    (
      '700 museum',
      context(),
      want(70000, 'EGP', category: 'travel_activities', keyword: 'museum'),
    ),
    // k and m suffixes.
    (
      '150k pho cash',
      context(),
      want(15000000, 'EGP', category: 'food', keyword: 'pho'),
    ),
    (
      '150K pho',
      context(),
      want(15000000, 'EGP', category: 'food', keyword: 'pho'),
    ),
    (
      '1.5m rent',
      context(),
      want(150000000, 'EGP', category: 'bills_utilities', keyword: 'rent'),
    ),
    (
      '12.5k taxi',
      context(),
      want(1250000, 'EGP', category: 'transport', keyword: 'taxi'),
    ),
    (
      '1.25k coffee',
      context(currency: 'VND'),
      want(1250, 'VND', category: 'food', keyword: 'coffee'),
    ),
    (
      '1.5m hotel',
      context(currency: 'VND'),
      want(1500000, 'VND', category: 'lodging', keyword: 'hotel'),
    ),
    // Thousands Shorthand: on for VND and IDR, and only for a bare number.
    (
      '150 pho',
      context(currency: 'VND'),
      want(150000, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      'pho 150',
      context(currency: 'VND'),
      want(150000, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      '150k pho',
      context(currency: 'VND'),
      want(150000, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      '12.5 pho',
      context(currency: 'VND'),
      want(12500, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      '150 pho',
      context(currency: 'VND', shorthand: {}),
      want(150, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      '150 pho',
      context(currency: 'IDR'),
      want(15000000, 'IDR', category: 'food', keyword: 'pho'),
    ),
    (
      '150 pho',
      context(),
      want(15000, 'EGP', category: 'food', keyword: 'pho'),
    ),
    (
      '150 vnd pho',
      context(),
      want(150000, 'VND', category: 'food', keyword: 'pho'),
    ),
    (
      '150 pho',
      context(shorthand: {'EGP'}),
      want(15000000, 'EGP', category: 'food', keyword: 'pho'),
    ),
    // Currency codes and symbols.
    (
      '20 usd taxi',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'taxi'),
    ),
    (
      'taxi 20 USD',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'taxi'),
    ),
    (
      'USD 20 taxi',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'taxi'),
    ),
    (
      '20usd taxi',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'taxi'),
    ),
    (
      '2k usd hotel',
      context(),
      want(200000, 'USD', category: 'lodging', keyword: 'hotel'),
    ),
    (
      '2kusd hotel',
      context(),
      want(200000, 'USD', category: 'lodging', keyword: 'hotel'),
    ),
    (
      '\$12 lunch',
      context(),
      want(1200, 'USD', category: 'food', keyword: 'lunch'),
    ),
    (
      '12\$ lunch',
      context(),
      want(1200, 'USD', category: 'food', keyword: 'lunch'),
    ),
    (
      '\$ 12 lunch',
      context(),
      want(1200, 'USD', category: 'food', keyword: 'lunch'),
    ),
    (
      '€5 coffee',
      context(),
      want(500, 'EUR', category: 'food', keyword: 'coffee'),
    ),
    (
      '5 eur coffee',
      context(),
      want(500, 'EUR', category: 'food', keyword: 'coffee'),
    ),
    (
      '£4.50 tea',
      context(),
      want(450, 'GBP', category: 'food', keyword: 'tea'),
    ),
    (
      '₫150k pho',
      context(),
      want(150000, 'VND', category: 'food', keyword: 'pho'),
    ),
    ('20 jpy ramen', context(), want(20, 'JPY', keyword: 'ramen')),
    (
      '5 egp tea',
      context(currency: 'USD'),
      want(500, 'EGP', category: 'food', keyword: 'tea'),
    ),
    // A word that is also a currency code only counts when it is written as one.
    (
      '5 cup coffee',
      context(),
      want(500, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      '5 CUP coffee',
      context(),
      want(500, 'CUP', category: 'food', keyword: 'coffee'),
    ),
    (
      'coffee cup 5',
      context(),
      want(500, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    // Accounts: by name, by last 4 digits, and cash.
    (
      '50 groceries visa',
      context(),
      want(
        5000,
        'EGP',
        account: 'visa',
        category: 'groceries',
        keyword: 'groceries',
      ),
    ),
    (
      'Visa 50 groceries',
      context(),
      want(
        5000,
        'EGP',
        account: 'visa',
        category: 'groceries',
        keyword: 'groceries',
      ),
    ),
    (
      '75 coffee cib bank',
      context(),
      want(7500, 'EGP', account: 'cib', category: 'food', keyword: 'coffee'),
    ),
    (
      '20 taxi 4521',
      context(),
      want(
        2000,
        'EGP',
        account: 'visa',
        category: 'transport',
        keyword: 'taxi',
      ),
    ),
    (
      '20 usd taxi 9999',
      context(),
      want(
        2000,
        'USD',
        account: 'wise',
        category: 'transport',
        keyword: 'taxi',
      ),
    ),
    (
      '20 taxi wise',
      context(),
      want(
        2000,
        'USD',
        account: 'wise',
        category: 'transport',
        keyword: 'taxi',
      ),
    ),
    (
      'taxi 4521',
      context(),
      want(452100, 'EGP', category: 'transport', keyword: 'taxi'),
    ),
    (
      '20 usd taxi cash',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'taxi'),
    ),
    // Dates.
    (
      '30 coffee yesterday',
      context(),
      want(
        3000,
        'EGP',
        category: 'food',
        date: CalendarDay(2026, 12, 11),
        keyword: 'coffee',
      ),
    ),
    (
      'yesterday 30 coffee',
      context(),
      want(
        3000,
        'EGP',
        category: 'food',
        date: CalendarDay(2026, 12, 11),
        keyword: 'coffee',
      ),
    ),
    (
      '30 coffee today',
      context(),
      want(3000, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    // Arabic text, Arabic-Indic digits and the Arabic marks.
    (
      '٨٥ قهوة كاش',
      context(),
      want(8500, 'EGP', category: 'food', keyword: 'قهوه'),
    ),
    (
      'قهوة ٨٥',
      context(),
      want(8500, 'EGP', category: 'food', keyword: 'قهوه'),
    ),
    (
      '١٢٫٥ قهوة',
      context(),
      want(1250, 'EGP', category: 'food', keyword: 'قهوه'),
    ),
    (
      '١٬٢٠٠ فندق',
      context(),
      want(120000, 'EGP', category: 'lodging', keyword: 'فندق'),
    ),
    (
      '١٬٢٠٠٫٥٠ فندق',
      context(),
      want(120050, 'EGP', category: 'lodging', keyword: 'فندق'),
    ),
    (
      '٥٠٠ بنزين',
      context(),
      want(50000, 'EGP', category: 'transport', keyword: 'بنزين'),
    ),
    (
      '٥٠٠ البنزين',
      context(),
      want(50000, 'EGP', category: 'transport', keyword: 'بنزين'),
    ),
    (
      '٣٠ تاكسي أمس',
      context(),
      want(
        3000,
        'EGP',
        category: 'transport',
        date: CalendarDay(2026, 12, 11),
        keyword: 'تاكسي',
      ),
    ),
    (
      '٣٠ قهوة اليوم',
      context(),
      want(3000, 'EGP', category: 'food', keyword: 'قهوه'),
    ),
    (
      '٢٠ دولار تاكسي',
      context(),
      want(2000, 'USD', category: 'transport', keyword: 'تاكسي'),
    ),
    (
      '٢٠ تاكسي ٤٥٢١',
      context(),
      want(
        2000,
        'EGP',
        account: 'visa',
        category: 'transport',
        keyword: 'تاكسي',
      ),
    ),
    (
      '٥٠ صيدلية',
      context(),
      want(5000, 'EGP', category: 'health', keyword: 'صيدليه'),
    ),
    ('٥٠ ٢ ك', context(), null),
    ('١٥٠k فو', context(currency: 'VND'), want(150000, 'VND', keyword: 'فو')),
    (
      '١٥٠ قهوة',
      context(currency: 'VND'),
      want(150000, 'VND', category: 'food', keyword: 'قهوه'),
    ),
    // A learned Category beats the built-in one, and fills in an unknown word.
    (
      '12.5 coffee',
      context(learned: {'coffee': 'groceries'}),
      want(1250, 'EGP', category: 'groceries', keyword: 'coffee'),
    ),
    (
      '150 pho',
      context(currency: 'VND', learned: {'pho': 'gifts'}),
      want(150000, 'VND', category: 'gifts', keyword: 'pho'),
    ),
    (
      '40 zzz',
      context(learned: {'zzz': 'health'}),
      want(4000, 'EGP', category: 'health', keyword: 'zzz'),
    ),
    (
      '٤٠ قهوة',
      context(learned: {'قهوه': 'gifts'}),
      want(4000, 'EGP', category: 'gifts', keyword: 'قهوه'),
    ),
    // Not read: nothing is guessed.
    ('', context(), null),
    ('   ', context(), null),
    ('coffee', context(), null),
    ('0 coffee', context(), null),
    ('0.00 coffee', context(), null),
    ('12 34 coffee', context(), null),
    ('12 coffee 5', context(), null),
    ('1,2 coffee', context(), null),
    ('12.345 coffee', context(), null),
    ('1.5 yen sushi 1.5', context(), null),
    ('5xyz coffee', context(), null),
    ('12..5 coffee', context(), null),
    ('99999999999999999999 coffee', context(), null),
    ('99999999999999k coffee', context(), null),
    ('usd 20 eur coffee', context(), null),
    ('\$20 eur coffee', context(), null),
    ('20 coffee yesterday today', context(), null),
    ('20 coffee 4521 9999', context(), null),
    ('20 taxi 1234', context(), null),
    ('20 coffee visa wise', context(), null),
    ('20 coffee visa cash', context(), null),
    (
      '20 coffee',
      context(
        accounts: [
          visa,
          const ParserAccount(id: 'dup', currency: 'EGP', last4s: ['4521']),
        ],
      ),
      want(2000, 'EGP', category: 'food', keyword: 'coffee'),
    ),
    (
      '20 coffee 4521',
      context(
        accounts: [
          visa,
          const ParserAccount(id: 'dup', currency: 'EGP', last4s: ['4521']),
        ],
      ),
      null,
    ),
  ];

  for (final (text, ctx, expected) in cases) {
    test(
      '"$text" (${ctx.defaultCurrency}) -> ${expected?.amount ?? 'null'}',
      () {
        final got = parser.parse(text, ctx);
        if (expected == null) {
          expect(got, isNull);
          return;
        }
        expect(got, isNotNull);
        expect(got!.amount, expected.amount);
        expect(got.accountId, expected.account);
        expect(got.categoryId, expected.category);
        expect(got.paidDate, expected.date);
        expect(got.keyword, expected.keyword);
      },
    );
  }

  test('an amount in another currency than its Account says which', () {
    for (final line in [
      '20 usd taxi 4521',
      '20 usd taxi visa',
      'usd 20 visa',
    ]) {
      expect(
        () => parser.parse(line, context()),
        throwsA(
          isA<AccountCurrencyMismatch>()
              .having((e) => e.account, 'account', visa)
              .having((e) => e.amountCurrency, 'amountCurrency', 'USD'),
        ),
        reason: line,
      );
    }
    // The same currency as the Account is fine.
    expect(parser.parse('20 egp taxi 4521', context())!.accountId, 'visa');
  });

  test('copyWith changes only the fields it is given', () {
    final base = context(learned: const {'pho': 'groceries'});
    final next = base.copyWith(today: CalendarDay(2027, 1, 2));
    expect(next.today, CalendarDay(2027, 1, 2));
    expect(next.defaultCurrency, base.defaultCurrency);
    expect(next.accounts, base.accounts);
    expect(next.categoryIds, base.categoryIds);
    expect(next.learned, base.learned);
    expect(next.thousandsShorthand, base.thousandsShorthand);
  });

  test('the title is the typed words without amount, currency, account, '
      'date', () {
    String title(String line) => parser.parse(line, context())!.title;
    expect(title('85 coffee cash'), 'coffee');
    expect(title('Coffee at Starbucks 85 EGP visa'), 'Coffee at Starbucks');
    expect(title('50 usd taxi to airport wise yesterday'), 'taxi to airport');
    expect(title('85 قهوة كاش'), 'قهوة');
    expect(title('150k lunch'), 'lunch');
    // Nothing left: the caller falls back to the Category's name.
    expect(title('85 cash'), '');
  });

  test('the parser is only reached through its interface', () {
    // ignore: unnecessary_type_check
    expect(parser is QuickEntryParser, isTrue);
  });

  group('the Number format decides what 1.000 means', () {
    Money? amountOf(String line, NumberMarks marks, {String c = 'EGP'}) =>
        parser.parse(line, context(currency: c, marks: marks))?.amount;

    test('one thousand under dot, one under the others', () {
      expect(amountOf('1.000 coffee', NumberMarks.dot), Money(100000, 'EGP'));
      expect(
        amountOf('1.000 coffee', NumberMarks.standard, c: 'KWD'),
        Money(1000, 'KWD'),
      );
      expect(
        amountOf('1.000 coffee', NumberMarks.comma, c: 'KWD'),
        Money(1000, 'KWD'),
      );
      expect(amountOf('1.000 coffee', NumberMarks.standard), Money(100, 'EGP'));
    });

    group('Default reads in the style of the currency the Entry gets', () {
      const pho = ParserAccount(id: 'pho', currency: 'VND', names: ['pho']);
      Money? read(String line, String currency) => parser
          .parse(line, context(currency: currency, accounts: const [cib, pho]))
          ?.amount;

      test('an Account\'s currency, not the Default Currency\'s', () {
        // CIB is an EGP account: comma rule, so 12.346 has too many decimals.
        expect(read('12.346 cib bank', 'EUR'), isNull);
        expect(read('1.500 pho', 'EGP'), Money(1500, 'VND'));
      });

      test('an Arabic currency word', () {
        expect(read('1.500 يورو', 'EGP'), Money(150000, 'EUR'));
      });

      test('a lowercase word that is also a code is only a word', () {
        expect(read('try coffee 1.250', 'EGP'), Money(125, 'EGP'));
        expect(read('cop coffee 12.5', 'EGP'), Money(1250, 'EGP'));
        expect(read('try coffee 1.500', 'EUR'), Money(150000, 'EUR'));
      });

      test('a mark is only retried as a decimal, never as a group', () {
        expect(read('1,234 eur', 'EGP'), isNull);
        expect(read('1,234 EUR', 'EGP'), isNull);
        expect(read('12.500 pho', 'EGP'), Money(12500, 'VND'));
        expect(read('12.5 pho', 'EGP'), Money(12500, 'VND'));
        expect(read('12.5 eur', 'EGP'), Money(1250, 'EUR'));
      });
    });

    test('Default reads in the style of the named or the default currency', () {
      Money? read(String line, String currency) => parser
          .parse(line, context(currency: currency, accounts: const []))
          ?.amount;
      expect(read('1.000 coffee', 'EUR'), Money(100000, 'EUR'));
      expect(read('1.000,50 coffee', 'EUR'), Money(100050, 'EUR'));
      // The line names its currency: that one's style wins.
      expect(read('1.000,50 eur coffee', 'EGP'), Money(100050, 'EUR'));
      expect(read('1,000.50 usd coffee', 'EUR'), Money(100050, 'USD'));
      expect(read('1.000 coffee', 'EGP'), Money(100, 'EGP'));
      // A dot-style line that only reads the other way still reads.
      expect(read('12.5 pho', 'VND'), Money(12500, 'VND'));
    });

    test('under dot a comma is the decimal and Arabic marks still work', () {
      expect(amountOf('12,5 coffee', NumberMarks.dot), Money(1250, 'EGP'));
      expect(
        amountOf('1.000,50 coffee', NumberMarks.dot),
        Money(100050, 'EGP'),
      );
      expect(amountOf('١٢٫٥ coffee', NumberMarks.dot), Money(1250, 'EGP'));
    });
  });
}
