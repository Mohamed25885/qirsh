import 'calendar_day.dart';
import 'money.dart';
import 'number_marks.dart';
import 'quick_entry_keywords.dart';

export 'quick_entry_keywords.dart';

/// Lower case, no Arabic diacritics, and one spelling of the letters Arabic
/// writers mix up, so a word matches however it was typed. Category rules are
/// stored under a keyword in this form (ADR 0021).
String normaliseKeyword(String word) => word
    .toLowerCase()
    .replaceAll(RegExp('[ً-ٟـ]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه');

/// A bank or credit Account the parser can name. A Cash Wallet isn't listed:
/// "cash" always means the Cash Wallet of the amount's currency.
final class ParserAccount {
  const ParserAccount({
    required this.id,
    required this.currency,
    this.names = const [],
    this.last4s = const [],
  });

  final String id;
  final String currency;

  /// What the user may call it: its name, and its Debit Cards' names.
  final List<String> names;

  /// The last 4 digits of its Debit Cards.
  final List<String> last4s;
}

/// Everything the parser needs to know about the user, so it stays pure.
final class QuickEntryContext {
  const QuickEntryContext({
    required this.defaultCurrency,
    required this.today,
    required this.categoryIds,
    this.accounts = const [],
    this.learned = const {},
    this.thousandsShorthand = defaultThousandsShorthand,
    this.marks = NumberMarks.standard,
  });

  /// The currency of an amount that names none. In a Trip it will be the
  /// Trip's last-used currency; the Trip arrives with its ticket (#12).
  final String defaultCurrency;
  final CalendarDay today;
  final List<ParserAccount> accounts;

  /// A Category's id by its built-in key, including `other`.
  final Map<String, String> categoryIds;

  /// The Category ids the user corrected to, by keyword (see
  /// [ParsedExpense.keyword]). They beat the built-in words.
  final Map<String, String> learned;

  /// The currencies that have Thousands Shorthand on.
  final Set<String> thousandsShorthand;

  /// The Number format: with `dot`, "1.000" is a thousand and "1,5" one and
  /// a half (ADR 0030).
  final NumberMarks marks;

  /// The same, with the given fields replaced.
  QuickEntryContext copyWith({
    String? defaultCurrency,
    CalendarDay? today,
    List<ParserAccount>? accounts,
    Map<String, String>? categoryIds,
    Map<String, String>? learned,
    Set<String>? thousandsShorthand,
    NumberMarks? marks,
  }) => QuickEntryContext(
    defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    today: today ?? this.today,
    categoryIds: categoryIds ?? this.categoryIds,
    accounts: accounts ?? this.accounts,
    learned: learned ?? this.learned,
    thousandsShorthand: thousandsShorthand ?? this.thousandsShorthand,
    marks: marks ?? this.marks,
  );
}

/// Thousands Shorthand is on for these currencies until the user changes it.
// shortcut: no screen changes this per currency yet, so the default is the
// only setting; add the Money setting when a Settings ticket needs it.
const defaultThousandsShorthand = {'VND', 'IDR'};

/// A line of quick entry, read. It is a draft: the user confirms it before
/// anything is saved.
final class ParsedExpense {
  const ParsedExpense({
    required this.amount,
    required this.categoryId,
    required this.paidDate,
    this.accountId,
    this.keyword,
    this.title = '',
  });

  final Money amount;

  /// A named bank or credit Account, or null for the Cash Wallet of
  /// [amount]'s currency.
  final String? accountId;
  final String categoryId;
  final CalendarDay paidDate;

  /// The word that chose the Category, or else the first word nothing
  /// recognised. Corrections are remembered under it. Null if there was none.
  final String? keyword;

  /// The default Title: the words typed besides the amount, currency, Account
  /// and date, as typed. Empty when there were none; the caller then names it
  /// after the Category (ADR 0027).
  final String title;
}

/// A line that names an amount in another currency than the bank or credit
/// Account it names. An Expense is in its Account's currency (ADR 0004), and
/// the Add Entry form can't enter one either, so the user is told why.
final class AccountCurrencyMismatch implements Exception {
  const AccountCurrencyMismatch({
    required this.account,
    required this.amountCurrency,
  });

  final ParserAccount account;
  final String amountCurrency;
}

/// Turns one typed line into a draft Expense. Everything that reads quick
/// entry goes through this interface, so a phone's built-in language model
/// can replace the rules in v2 (ADR 0021).
abstract interface class QuickEntryParser {
  /// The draft [text] describes, or null if it isn't clear: nothing is
  /// guessed. Throws [AccountCurrencyMismatch] when the line is clear but
  /// puts an amount in another currency than its Account's.
  ParsedExpense? parse(String text, QuickEntryContext context);
}

/// The v1 parser: deterministic rules, no model (ADR 0021).
final class RuleQuickEntryParser implements QuickEntryParser {
  RuleQuickEntryParser();

  static final _keywordCategory = {
    for (final e in quickEntryKeywords.entries)
      for (final w in e.value) _norm(w): e.key,
  };

  static const _symbols = {
    r'$': 'USD',
    '€': 'EUR',
    '£': 'GBP',
    '₫': 'VND',
    '¥': 'JPY',
    '₹': 'INR',
    '₩': 'KRW',
    '₽': 'RUB',
    '₺': 'TRY',
    '₪': 'ILS',
    '฿': 'THB',
    '₱': 'PHP',
    '₴': 'UAH',
    '₦': 'NGN',
  };

  /// Currency words in Arabic. Ambiguous ones (ريال, دينار) are left out.
  static const _currencyWords = {
    'جنيه': 'EGP',
    'دولار': 'USD',
    'يورو': 'EUR',
    'درهم': 'AED',
    'دونج': 'VND',
  };

  /// Currency codes that are also English words: they count only in capitals.
  static const _wordLike = {
    'all', 'try', 'top', 'pen', 'mad', 'sos', 'cup', 'gel', 'bam', 'lak', //
    'mop', 'bob', 'ron', 'won', 'rub',
  };

  static final _cashWords = {
    for (final w in ['cash', 'كاش', 'نقد', 'نقدا']) _norm(w),
  };
  static final _today = {
    for (final w in ['today', 'اليوم']) _norm(w),
  };
  static final _yesterday = {
    for (final w in ['yesterday', 'أمس']) _norm(w),
  };

  /// A number, a k or m suffix and a currency code stuck together: `150k`,
  /// `20usd`, `2kusd`.
  static final _amountToken = RegExp(r'^([\d.,]+)([km]?)([a-z]{3})?$');

  static const _norm = normaliseKeyword;

  @override
  ParsedExpense? parse(String text, QuickEntryContext context) {
    final read = _parse(text, context);
    // Under Default a line in a dot-style currency that can't be read that
    // way ("12.5 pho" with the shorthand) is read once more in the comma
    // style, so what people already type keeps working. A forced format is
    // never second-guessed.
    return read == null && context.marks == NumberMarks.standard
        ? _parse(text, context.copyWith(marks: NumberMarks.comma))
        : read;
  }

  ParsedExpense? _parse(String text, QuickEntryContext context) {
    final tokens = _tokenise(text);
    // The amount is read in the style of the currency the line names, or else
    // of the Default Currency (the Number format, ADR 0030).
    final line = _readTokens(
      tokens,
      context.marks.resolve(_namedCurrency(tokens) ?? context.defaultCurrency),
    );
    if (line == null || !_currencyNextToAmount(line, tokens)) return null;
    final found = _findAccount(line, context);
    if (found == null) return null;
    final currency = _currency(line, found.account, context);
    final amount = _amount(
      line.number,
      currency,
      _scale(line, currency, context),
    );
    if (amount == null) return null;
    final category = _category(found.unread, context);
    if (category == null) return null;
    return ParsedExpense(
      amount: amount,
      accountId: found.account?.id,
      categoryId: category.id,
      paidDate: _date(line, context),
      keyword: category.keyword,
      title: [for (final i in found.unreadAt) tokens[i]].join(' '),
    );
  }

  /// The words of [text], without the punctuation around them.
  static List<String> _tokenise(String text) => [
    for (final t in text.trim().split(RegExp(r'\s+')))
      t.replaceAll(RegExp(r'^[,;:!?،؛]+|[,;:!?،؛]+$'), ''),
  ].where((t) => t.isNotEmpty).toList();

  /// The currency a line names by a code or a symbol, if any, before the
  /// amount is read. Currency words and an Account's currency are not looked
  /// for: such a line is read in the Default Currency's style.
  static String? _namedCurrency(List<String> tokens) {
    for (final t in tokens) {
      final code = RegExp(r'^(?:[\d.,٠-٩٫٬]+[km]?)?([A-Za-z]{3})$')
          .firstMatch(t)?[1]
          ?.toUpperCase();
      if (code != null && Money.currencies.contains(code)) return code;
      final symbol = _symbols[t[0]] ?? _symbols[t[t.length - 1]];
      if (symbol != null) return symbol;
    }
    return null;
  }

  /// First pass: what each token is, and so the amount. Null when a token
  /// that looks like a number isn't one, or there is a second amount.
  static _Line? _readTokens(List<String> tokens, NumberMarks marks) {
    final line = _Line();
    for (final (i, raw) in tokens.indexed) {
      var t = Money.normaliseDigits(raw, marks: marks);
      // A currency symbol stuck to the front or the back of a number.
      final symbol = _symbols[t[0]] ?? _symbols[t[t.length - 1]];
      if (symbol != null && RegExp(r'\d').hasMatch(t)) {
        line.currencies.add(symbol);
        t = t.replaceAll(
          RegExp('[${RegExp.escape(_symbols.keys.join())}]'),
          '',
        );
      } else if (_symbols.containsKey(t)) {
        line.codeAt[i] = _symbols[t]!;
        continue;
      }
      if (RegExp(r'^[\d.,]*\d').hasMatch(t)) {
        final m = _amountToken.firstMatch(t.toLowerCase());
        if (m == null) return null;
        final code = m[3]?.toUpperCase();
        if (code != null) {
          if (!Money.currencies.contains(code)) return null;
          line.currencies.add(code);
        }
        if (line.numberAt < 0) {
          line.number = m[1]!;
          line.suffix = m[2]!;
          line.numberAt = i;
        } else if (m[2]!.isEmpty && code == null && m[1]!.length == 4) {
          line.extraNumbers.add(m[1]!);
        } else {
          return null;
        }
        continue;
      }
      final word = _norm(raw);
      if (_today.contains(word)) {
        line.wantsToday = true;
      } else if (_yesterday.contains(word)) {
        line.wantsYesterday = true;
      } else if (_currencyWords.containsKey(word)) {
        line.codeAt[i] = _currencyWords[word]!;
      } else if (RegExp(r'^[A-Za-z]{3}$').hasMatch(raw) &&
          Money.currencies.contains(raw.toUpperCase()) &&
          (raw == raw.toUpperCase() ||
              !_wordLike.contains(raw.toLowerCase()))) {
        line.codeAt[i] = raw.toUpperCase();
      } else {
        line.words[i] = word;
      }
    }
    if (line.numberAt < 0 || (line.wantsToday && line.wantsYesterday)) {
      return null;
    }
    return line;
  }

  /// A loose currency counts only right next to the amount; anywhere else it
  /// is a plain word. False when the line names two currencies, or has a lone
  /// symbol away from the amount.
  static bool _currencyNextToAmount(_Line line, List<String> tokens) {
    for (final e in line.codeAt.entries) {
      if ((e.key - line.numberAt).abs() == 1) {
        line.currencies.add(e.value);
      } else if (!_symbols.containsValue(e.value) || tokens[e.key].length > 1) {
        line.words[e.key] = _norm(tokens[e.key]);
      } else {
        return false;
      }
    }
    return line.currencies.length <= 1;
  }

  /// Accounts: cash, names and last 4 digits. Null when the line names two
  /// Accounts, or an unknown card; [unread] is the words nothing used.
  static ({ParserAccount? account, List<String> unread, List<int> unreadAt})?
  _findAccount(_Line line, QuickEntryContext context) {
    var cash = false;
    final named = <String>{};
    final remaining = line.words.entries.toList()
      ..sort((a, b) => a.key - b.key);
    final rest = [for (final e in remaining) e.value];
    for (final a in context.accounts) {
      for (final name in a.names) {
        final n = _norm(name).split(' ');
        for (var s = 0; s + n.length <= rest.length; s++) {
          if (_sameWords(rest.sublist(s, s + n.length), n)) {
            named.add(a.id);
            for (var k = 0; k < n.length; k++) {
              rest[s + k] = '';
            }
          }
        }
      }
    }
    for (var i = 0; i < rest.length; i++) {
      if (_cashWords.contains(rest[i])) {
        cash = true;
        rest[i] = '';
      }
    }
    for (final last4 in line.extraNumbers) {
      final owners = context.accounts.where((a) => a.last4s.contains(last4));
      if (owners.isEmpty) return null;
      named.addAll(owners.map((a) => a.id));
    }
    if (named.length > 1 || (cash && named.isNotEmpty)) return null;
    return (
      account: named.isEmpty
          ? null
          : context.accounts.firstWhere((a) => a.id == named.single),
      unread: [
        for (final w in rest)
          if (w.isNotEmpty) w,
      ],
      // Where in the line each unread word was.
      unreadAt: [
        for (var i = 0; i < rest.length; i++)
          if (rest[i].isNotEmpty) remaining[i].key,
      ],
    );
  }

  /// The amount's currency: the one written, else the Account's, else the
  /// Default Currency. Throws [AccountCurrencyMismatch] when the Account is in
  /// another one (an Expense is in its Account's currency).
  static String _currency(
    _Line line,
    ParserAccount? account,
    QuickEntryContext context,
  ) {
    final explicit = line.currencies.firstOrNull;
    if (account != null && explicit != null && explicit != account.currency) {
      throw AccountCurrencyMismatch(account: account, amountCurrency: explicit);
    }
    return explicit ?? account?.currency ?? context.defaultCurrency;
  }

  static int _scale(_Line line, String currency, QuickEntryContext context) =>
      switch (line.suffix) {
        'k' => 1000,
        'm' => 1000000,
        _ => context.thousandsShorthand.contains(currency) ? 1000 : 1,
      };

  /// The Category: the user's corrections first, then the built-in words;
  /// else Other. Null only when there is no Other. [keyword] is the word that
  /// chose it, or else the first word nothing recognised.
  static ({String id, String? keyword})? _category(
    List<String> unread,
    QuickEntryContext context,
  ) {
    final match =
        _firstMatch(unread, (w) => context.learned[w]) ??
        _firstMatch(unread, (w) {
          final key = _keywordCategory[w];
          return key == null ? null : context.categoryIds[key];
        });
    if (match != null) return match;
    final other = context.categoryIds['other'];
    return other == null ? null : (id: other, keyword: unread.firstOrNull);
  }

  /// The first of [words] that [lookup] knows, also trying it without a
  /// leading `ال`.
  static ({String id, String? keyword})? _firstMatch(
    List<String> words,
    String? Function(String word) lookup,
  ) {
    for (final w in words) {
      for (final candidate in [w, if (w.startsWith('ال')) w.substring(2)]) {
        final id = lookup(candidate);
        if (id != null) return (id: id, keyword: candidate);
      }
    }
    return null;
  }

  static CalendarDay _date(_Line line, QuickEntryContext context) =>
      line.wantsYesterday ? context.today.plusDays(-1) : context.today;

  static bool _sameWords(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// [number] times [scale], in [currency], or null when it is not a number,
  /// has more decimals than the result can hold, or is too big.
  ///
  /// Read like [Money.tryParse] reads an amount, but the decimals are counted
  /// after scaling, so `1.25` in `1.25k` isn't refused for a Dong.
  static Money? _amount(String number, String currency, int scale) {
    final match = RegExp(r'^(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d*))?$')
        .firstMatch(Money.normaliseDigits(number));
    if (match == null) return null;
    final fraction = match[2] ?? '';
    // digits / 10^fraction.length is the number; its minor units are that
    // times scale times 10^decimals, which must come out whole.
    final scaled =
        BigInt.parse(match[1]!.replaceAll(',', '') + fraction) *
        BigInt.from(scale) *
        BigInt.from(10).pow(Money.decimalsOf(currency));
    final unit = BigInt.from(10).pow(fraction.length);
    if (scaled % unit != BigInt.zero) return null;
    final minor = scaled ~/ unit;
    return minor.isValidInt && minor > BigInt.zero
        ? Money(minor.toInt(), currency)
        : null;
  }
}

/// What the first pass made of a line: the amount, and the loose words and
/// currencies still to be placed.
class _Line {
  String number = '', suffix = '';

  /// Where the amount is; -1 until one is found.
  int numberAt = -1;
  final currencies = <String>{};

  /// The 4-digit numbers after the amount: the last digits of a card.
  final extraNumbers = <String>[];

  /// Loose currency words, kept if next to the amount.
  final codeAt = <int, String>{};

  /// Everything else, by position.
  final words = <int, String>{};
  bool wantsToday = false, wantsYesterday = false;
}
