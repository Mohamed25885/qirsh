import 'calendar_day.dart';
import 'language_model.dart';
import 'money.dart';
import 'quick_entry_parser.dart';

/// What a Bank Message says happened to the user's money.
enum MessageKind {
  expense,
  withdrawal,
  income,
  refund,
  transferIn,
  transferOut,
  cardPayment,
}

/// Why a Review Item needs the user (ADR 0052).
enum ReviewReason {
  /// What happened isn't clear, or hasn't happened yet.
  kind,

  /// No amount, or more than one.
  amount,

  /// Which Account, or which Account paid a card off.
  account,

  /// The amount isn't in the Account's currency and there is no rate for it.
  currency,

  /// It says the payment failed, and that the money was taken.
  rejectedButTaken,

  /// It cancels an earlier payment.
  reversal,

  /// Not a message: a line the user typed outside Qirsh that couldn't become
  /// an Entry, such as one with no amount or no words (ADR 0067).
  typed,
}

/// What a [MessageReader] made of one Bank Message.
sealed class MessageReading {
  const MessageReading();
}

/// A code, an advert, a declined payment, a friend's text: nothing to show.
final class NotMoney extends MessageReading {
  const NotMoney();
}

/// A clear transaction: it becomes a Pending Entry.
final class MessageDraft extends MessageReading {
  const MessageDraft({
    required this.kind,
    required this.amount,
    required this.accountId,
    required this.day,
    required this.categoryId,
    this.title = '',
  });

  final MessageKind kind;
  final Money amount;
  final String accountId;
  final CalendarDay day;
  final String? categoryId;

  /// The shop, when the message names one, else empty.
  final String title;
}

/// Perhaps about money: it becomes a Review Item, with only what was certain.
final class UnclearMessage extends MessageReading {
  const UnclearMessage({
    required this.reason,
    required this.day,
    this.kind,
    this.amount,
    this.accountId,
  });

  final ReviewReason reason;
  final CalendarDay day;
  final MessageKind? kind;
  final Money? amount;
  final String? accountId;
}

/// Reads one Bank Message. SMS, notifications and shared text all go through
/// it, so a model can be added behind it later (ADR 0052).
abstract interface class MessageReader {
  /// [context]'s `today` is the day the message came. [sender] is who sent
  /// it, when that is known.
  MessageReading read(String text, QuickEntryContext context, {String? sender});
}

/// Whether [text] is written like a bank's message, not like a line typed for
/// quick entry.
bool isBankMessage(String text) {
  final m = _Message(text);
  final done = m.has(_done), card = m.tails.isNotEmpty;
  final money = m.amounts.isNotEmpty || m.hasBalance;
  return m.isCode ||
      done && (card || money) ||
      // "85 EGP coffee card 1111" is a typed line.
      card &&
          money &&
          (m.has(_rejected) ||
              m.has(_reversal) ||
              RuleMessageReader._kind(m) != null);
}

/// Whether two texts are one message, or one is a cut-off copy of the other,
/// ending in "…" as notifications do. Without that mark, "at Noon" and "at
/// Noon Cairo" are two purchases. A short start proves nothing either.
bool isSameText(String a, String b) {
  final x = a.trim(), y = b.trim();
  final (short, long) = x.length < y.length ? (x, y) : (y, x);
  final start = short.replaceFirst(RegExp(r'\s*(…|\.\.\.)$'), '');
  return short == long ||
      start != short && start.length >= 20 && long.startsWith(start);
}

/// What the on-device model makes of a message the rules couldn't settle
/// (ADR 0063). The user decides.
typedef MessageSuggestion = ({MessageKind? kind, Money? amount, String? title});

String messageQuestion(String text) =>
    '''
This is one message from a bank to its customer. It can be English or Arabic.
Say what happened to the customer's money. kind is one of: ${[for (final k in MessageKind.values) k.name].join(', ')}. Use "" when no money moved.
amount is what was paid or received, not a balance or a limit. currency is its 3 letter code. shop is where it was paid. Copy them exactly from the message. Use "" for anything that is not there.
Reply with only this JSON: {"kind":"","amount":"","currency":"","shop":""}

Message:
$text''';

/// What a language model's [answer] says about [text]. An amount or a shop
/// counts only when the message has it: a model can make things up.
MessageSuggestion? messageAnswer(String answer, String text) {
  final said = jsonIn(answer);
  if (said == null) return null;
  String field(String name) => fieldOf(said, name);
  final kind = MessageKind.values
      .where((k) => k.name.toLowerCase() == field('kind').toLowerCase())
      .firstOrNull;
  // The number, without the currency a model may put next to it.
  final number =
      RegExp(
        r'\d[\d.,]*',
      ).firstMatch(Money.normaliseDigits(field('amount')))?[0] ??
      '';
  final amounts = [
    for (final a in _Message(text).amounts)
      if (a != null && a == _Message._money(number, a.currency)) a,
  ];
  final code = field('currency').toUpperCase();
  final amount =
      amounts.where((a) => a.currency == code).firstOrNull ??
      amounts.firstOrNull;
  final title = nameIn(text, field('shop'));
  return kind == null && amount == null && title == null
      ? null
      : (kind: kind, amount: amount, title: title);
}

RegExp _words(String pattern) => RegExp(pattern);

// All patterns below run on text in `normaliseKeyword` form: lower case, no
// diacritics, ا for أإآ, ه for ة and ي for ى. `¤` stands for an amount.

/// A one-time code next to its number.
final _code = _words(
  r'(\botp|\bpasscode|\bpassword|\bcode|(رمز|كود)(\s(الموافقه|العمليه|المرجع))?|كلمه السر|كلمه المرور|الرقم السري|لمره واحده)'
  r'([\s:#.-]*|[^\d.]{0,60}(\bis|هو|:)\s*)\d{4,8}\b'
  r'|\b\d{4,8}\b\s*(is|as|هو)\s[^\d.]{0,30}(otp|code|password|رمز|كود)'
  r'|(\b(use|enter)|استخدم|ادخل|اكتب)\s\d{4,8}\b',
);

/// A code a real payment carries, after what was paid. Before it, it is one to
/// type in: "authorization code 482913 for a purchase of EGP 500".
final _paymentCode = _words(
  r'(\b(approval|auth|authorization|ref|reference|transaction)\s(code|no|number)|(رمز|كود)\s(الموافقه|العمليه|المرجع))'
  r'[\s:#.-]*\d{4,}',
);

final _advert = _words(
  r'\d\s?[%٪]|\boff\b|\boffers?\b|\bpromo|\bwin\b|\bapply now\b|\bdiscount|\benjoy\b|\bup to\b|\byou can\b|\bsave\b|عرض|عروض|اربح|خصومات|وفر|استمتع|حتي|مشترياتك|عند الدفع',
);

final _statement = _words(
  r'\bstatement\b|\bminimum payment\b|\bdue date\b|\bis due\b|كشف حساب|الحد الادني|تاريخ الاستحقاق',
);

/// It says something was done, as a bank says it.
final _done = _words(
  r'\b(was|were|been|is)\s(successfully\s)?(charged|debited|credited|deducted|withdrawn|transferred|refunded|reversed|declined|processed|completed|received|sent|made|successful|paid|used)\b'
  r'|\byou(\shave)?\s(paid|spent|received|sent|transferred|withdrew|purchased)\b'
  r'|(?<!\S)(تم|تمت)\s',
);

/// Money moved, whatever else the message says. "On every transaction" is an
/// advert's.
final _happened = _words(
  r'(?<!\bbe )\b(debited|credited|deducted|withdrew|withdrawn|trx|txn)\b'
  r'|(?<!\b(every|each|per|any|next|first|all)\s)\btransaction\b'
  r'|(?<!(?<!\S)(كل|اي|اول)\s)(?<!\S)(ال)?(عمليه|حركه|معامله)(?!\S)',
);

/// A movement with its amount right next to it, which an advert seldom has.
final _paidAmount = _words(
  r'\b(purchase|payment|withdrawal|transfer)\s(of\s|for\s)?¤|\bpurchase at\b.{0,40}¤'
  r'|\bpaid\s¤|^\s*¤\s(at|عند|لدي)\s|(?<!\S)شراء\s.{0,40}\sب(مبلغ|قيمه)\s¤'
  r'|¤\s((was|has been)\s)?(spent|paid|sent|received)\b'
  r'|(?<!\S)(شراء|سحب|دفع|تحويل|حواله)\s(ب?(مبلغ|قيمه)\s)?¤',
);

/// A number that looks like money, in a currency the rules can't read.
final _unreadAmount = _words(
  r'(?<!\d|\d[.,:/]|\b(at|until)\s|الساعه\s)\d[\d,]*\.\d{2,3}(?![\d.:/]|\s?[ap]m\b)|(?<![\d,])\d{1,3}(,\d{3})+'
  r'|(\bamount\b|مبلغ|قيمه)\D{0,12}\d|[$€£¥₹₦₩₫₺₽]\s?\d',
);

/// "Call 19666": a number, but not an amount.
final _hotline = _words(r'(\b(call|sms|dial|contact)\b|اتصل|كلمنا)\D{0,15}\d+');

final _bankWord = _words(r'\b(card|account|acct|bank)\b|بطاق|حساب|بنك');

final _reversal = _words(
  r'\breversal\b|\breversed\b|\bcancell?ed\b|\bcancellation\b|\bvoided\b|\breleased\b'
  r'|(?<![ء-ي])(ال)?(الغاء|ملغاه|ملغيه|ملغي|عكس|فك حجز)(?![ء-ي])',
);

final _rejected = _words(
  r'\b(declined|rejected|failed|unsuccessful|refused|insufficient)\b'
  r'|\b(not|unable to|(could|did) ?n.t)\s(been\s|be\s)?(go through|complete|process|approve|authori[sz]e|successful)'
  r'|رفض|مرفوض|فشل|(?<!\S)ما?تمتش|تعذر|غير كاف|(?<!\S)لم\s(تتم|يتم|تنجح)',
);

final _taken = _words(r'\b(debited|charged|deducted|taken)\b|خصم');
final _notTaken = _words(
  r"(\b(not|no|nothing|never|without)\b|n't\b)((?!\b(but|and)\b)[^.,]){0,25}\b(debited|charged|deducted|taken)\b"
  r'|(لم|لن)\s(يتم\s)?(ال)?(يخصم|خصم)|(دون|بدون)\s(اي\s)?(ال)?خصم',
);

final _future = _words(r'\b(will|shall)\sbe\b|\bscheduled\b|سيتم|سوف');

/// It isn't settled, or asks, or offers something on top.
final _doubt = _words(
  r'[?؟]|\bcash ?back\b|\bcan be\b|\bpending\b|\bon hold\b|\bhold on\b|\bunder review\b|\bon its way\b|\bpoints\b|قيد|نقاط|كاش باك',
);

final _withdrawal = _words(r'\bwithdr[ae]w|سحب');

/// What the rules don't sort: money put in, and fees.
final _otherMove = _words(
  r'\bdeposit|\bfees?\b|\bcommission\b|\binterest\b|ايداع|رسوم|مصاريف|عموله|فوائد',
);
final _refund = _words(
  r'\brefund(?!s?\s(within|policy))|استرداد|استرجاع|مرتجع',
);
final _cardPayment = _words(
  r'\bcredit card payment\b|\bpayment\b.{0,40}\b(received|towards|to)\b.{0,30}\bcredit card\b'
  r'|\bfor your payment\b'
  r'|\b(paid|payment|transferred|transfer|sent)\b.{0,40}\bto (your )?(credit )?card\b'
  r'|سداد\s(مديونيه|بطاق|مستحقات)'
  r'|(دفع|سداد|تحويل).{0,30}((?<![ء-ي])ل(ل)?بطاق|الي\s(ال)?بطاق)',
);
final _transfer = _words(r'\btransfer|\binstapay\b|تحويل|حواله');
final _moneyIn = _words(
  r'\breceived\b|\bincoming\b|\bcredited\b|\bpaid you\b|\bwere paid\b|(?<!charged )(?<!debited )\b(in)?to (your )?(bank |debit )?(account|card|a/c)\b|\btransfer in\b|الي\s(حسابك|بطاقتك)|وارد|استلام|استقبال|اضاف',
);
final _moneyOut = _words(
  r'\bfrom your\b|\bsent\b|\bdebited\b|\boutgoing\b|من\s(حسابك|بطاقتك)|صادر|خصم',
);
final _debited = _words(r'\b(charged|debited|deducted)\b|خصم');
final _salary = _words(r'\bsalary\b|\bpayroll\b|راتب|مرتب');
final _purchase = _words(
  r'\bcharged\b|\bpurchase|\bspent\b|\bpaid\b|شراء|مشتريات|دفع',
);

/// These are spending only when the message names a shop too.
final _debit = _words(
  r'\bdebited\b|\bdeducted\b|\bpayment\b|\btransaction\b|\bused\b|عمليه'
  // On its own it can be a discount.
  r'|(?<!\S)(و?تم)\sخصم|خصم.{0,40}من\s(ال)?(حساب|بطاق)',
);

/// How banks write a currency besides its ISO code in capitals. Longest
/// first. The last two are of several countries, so their amount can't be read.
const _currencyWords = {
  'جنيه استرليني': 'GBP',
  'جنيها مصريا': 'EGP',
  'جنيه مصري': 'EGP',
  'جنيها': 'EGP',
  'جنيه': 'EGP',
  'ج.م': 'EGP',
  'جم': 'EGP',
  'L.E.': 'EGP',
  'LE': 'EGP',
  'egp': 'EGP',
  'Egp': 'EGP',
  'usd': 'USD',
  'دولار': 'USD',
  'يورو': 'EUR',
  'درهم': 'AED',
  'E£': 'EGP',
  ...RuleQuickEntryParser.symbols,
  'ريال': '',
  'دينار': '',
};

const _letter = 'A-Za-z\u0621-\u064A';
final _currency =
    '(?<![$_letter])(?:'
    '${[..._currencyWords.keys, ...Money.currencies].map(RegExp.escape).join('|')}'
    ')(?![$_letter])';
const _number = r'(?<![\d.,/])\d[\d.,]*';

/// `EGP 90`, or `90 EGP` when no other number follows the currency.
final _amount = RegExp(
  '($_currency)[ .:]{0,2}($_number)|($_number) ?($_currency)(?! ?\\d)',
);

/// Words before an amount that is a balance or a limit, not the payment.
final _balance = _words(
  r'balance|available|limit|\b(avl|bal)\b|(?<!شحن\S{0,3}\s)رصيد|متاح|الحد',
);

/// Between a balance's word and an amount, these make it unsure which it is:
/// "balance after purchase EGP 90".
final _movement = _words(
  r'purchase|withdraw|payment|transfer|(debited|deducted|charged)\s(for|with|by)\b|شراء|خصم|سحب|تحويل'
  // "Balance after the transaction EGP 500" is only a balance.
  r'|transaction\s(of|for)|عمليه\s\S',
);

final _date = RegExp(
  r'(?<![\d/.-])(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})(?![\d/-])'
  r'|(?<![\d/.-])(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)',
);

/// The last digits of a card or an Account: `card ending 1234`, `**1234`.
final _tail = _words(
  r'(?:\b(?:card|account|acct|a/c|ending)\b|بطاق[ء-ي]*|حساب[ء-ي]*)'
  r'[^\d.,¤]{0,30}(\d{4,})|[*x•#]{2,}\s?(\d{4})\b',
);

/// "If this wasn't you, call us": advice, not what happened.
final _advice = _words(
  r"(\bif\b|\b(not|didn't)\b[^.]{0,20}(\bby you\b|\byou\?)|\bdidn't\b[^.]{0,20}\bthis|(?<!\S)(و?اذا|و?في حاله?|لو|و?ان (لم|كنت))(?!\S))"
  r'([^.]|\.(?=\d))*',
);

final _shop = [
  _words(
    r'\bat\s+(?!(?:your|the|any)\b)(?=[^\d¤])(.+?)(?=\s+(?:on|using|with|via|for|from|was|is|has|by|and|at|ref|reference|auth|approval|code|trace|call|txn|trx|avl|available|balance)\b|\s*[.,;¤](?:\s|$)|\s*$)',
  ),
  _words(
    r'(?:^|\s)(?:عند|لدي)\s+(?=[^\d¤])(.+?)(?=\s+(?:بتاريخ|في|يوم|الساعه|باستخدام|من|ب|بمبلغ|ببطاق[ء-ي]*|رقم|كود|رمز|مرجع|اتصل|للاستفسار|الرصيد|رصيدك|المتاح)(?:\s|$)|\s*[.,،¤](?:\s|$)|\s*$)',
  ),
  // A Refund comes from its shop.
  _words(
    r'\bfrom\s+(?!(?:your|the|account|card|a/c)\b)(?=[^\d¤])(.+?)(?=\s+(?:to|on|of|for|was|is|has)\b|\s*[.,;¤]|\s*$)',
  ),
];

/// One message, taken apart: its amounts, its dates and its card digits, and
/// what is left as [text] (as written) and [words] (to match patterns on).
class _Message {
  _Message(String raw) {
    var left = Money.normaliseDigits(raw)
        .replaceAll(
          RegExp('[\u064B-\u065F\u0640\u200B-\u200F\u2066-\u2069]'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    all = normaliseKeyword(left);
    left = left.replaceAllMapped(_date, (m) {
      dates.add(m);
      return ' ';
    });
    left = left.replaceAllMapped(_amount, (m) {
      final before = left.substring(m.start < 30 ? 0 : m.start - 30, m.start);
      final code = _currencyWords[m[1] ?? m[4]!] ?? (m[1] ?? m[4]!);
      final money = _money(m[2] ?? m[3]!, code);
      // A balance follows its word with no other number between them.
      final since = normaliseKeyword(before.split(RegExp(r'\d')).last);
      final balance = _balance.allMatches(since).lastOrNull;
      final unsure =
          balance != null && _movement.hasMatch(since.substring(balance.end));
      if (balance != null && !unsure) {
        hasBalance = true;
        return ' ';
      }
      amounts.add(unsure ? null : money);
      return ' ¤ ';
    });
    text = left.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Blanked, not cut, so [words] and [text] stay in step.
    words = normaliseKeyword(text)
        .replaceAllMapped(_advice, (m) => ' ' * m[0]!.length);
    for (final m in _tail.allMatches(words)) {
      final digits = m[1] ?? m[2]!;
      tails.add(digits.substring(digits.length - 4));
    }
  }

  /// Everything, before anything was taken out.
  late final String all;
  late final String text;
  late final String words;

  /// What it says was paid. A null is an amount that can't be read.
  final amounts = <Money?>[];
  final dates = <Match>[];
  final tails = <String>{};
  bool hasBalance = false;

  /// A one-time code, and not a payment that carries its own code.
  bool get isCode {
    final paid = all.indexOf(_amount);
    return _code.hasMatch(
      all.replaceAllMapped(
        _paymentCode,
        (m) => paid >= 0 && m.start > paid ? ' ' : m[0]!,
      ),
    );
  }

  /// A number that looks like money, but isn't a balance or a limit.
  bool get hasUnreadAmount => _unreadAmount.allMatches(words).any((n) {
    final before = words.substring(n.start < 30 ? 0 : n.start - 30, n.start);
    return !_balance.hasMatch(before.split(RegExp(r'\d')).last);
  });

  bool has(RegExp pattern) => pattern.hasMatch(words);

  /// [number] as banks print it, whatever the user's Number format: the last
  /// mark is a decimal unless exactly three digits follow it.
  static Money? _money(String number, String code) {
    if (code.isEmpty) return null;
    var n = number.replaceAll(RegExp(r'[.,]+$'), '');
    final last = n.lastIndexOf(RegExp('[.,]'));
    if (last >= 0) {
      final after = n.length - last - 1;
      final marks = RegExp('[.,]').allMatches(n).map((m) => m[0]).toSet();
      final decimal =
          marks.length == 2 ||
          after != 3 ||
          n[last] == '.' && Money.decimalsOf(code) == 3;
      final whole = n.substring(0, last).replaceAll(RegExp('[.,]'), '');
      n = decimal
          ? '$whole.${n.substring(last + 1)}'
          : '$whole${n.substring(last + 1)}';
    }
    // "250.00" of a currency with no decimals is still 250.
    if (Money.decimalsOf(code) == 0) n = n.replaceAll(RegExp(r'\.0+$'), '');
    return Money.tryParse(n, code);
  }

  /// The day it names, day first, when that is today or up to a month ago.
  CalendarDay dayOr(CalendarDay today) {
    for (final m in dates) {
      final day = m[4] == null
          ? '${m[3]!.length == 2 ? '20${m[3]}' : m[3]}-${m[2]!.padLeft(2, '0')}-${m[1]!.padLeft(2, '0')}'
          : '${m[4]}-${m[5]!.padLeft(2, '0')}-${m[6]!.padLeft(2, '0')}';
      try {
        final read = CalendarDay.parse(day);
        if (read <= today && read >= today.plusDays(-31)) return read;
      } on Object {
        continue; // no such day
      }
    }
    return today;
  }

  String shop(MessageKind? kind) {
    if (kind != MessageKind.expense && kind != MessageKind.refund) return '';
    for (final pattern in _shop) {
      final m = pattern.firstMatch(words);
      if (m == null) continue;
      final at = m.start + m[0]!.indexOf(m[1]!);
      final name = text.substring(at, at + m[1]!.length).trim();
      // Never a number a message carries, such as a reference.
      if (name.length <= 40 && !name.contains(RegExp(r'\d{4}'))) return name;
    }
    return '';
  }
}

/// The rules (ADR 0052): they take only what a message says plainly, and
/// leave the rest to the user.
final class RuleMessageReader implements MessageReader {
  const RuleMessageReader();

  @override
  MessageReading read(
    String text,
    QuickEntryContext context, {
    String? sender,
  }) {
    final m = _Message(text);
    // Every NotMoney here has a reason of its own. A message with an amount and
    // none of them is asked about, however strange its wording (ADR 0052).
    final happened = m.has(_happened);
    final unreadAmount =
        m.amounts.isEmpty &&
        (!m.hasBalance && m.hasUnreadAmount ||
            happened &&
                m.words.replaceAll(_hotline, '').contains(RegExp(r'\d')));
    // No amount, and no card's digits.
    if (m.amounts.isEmpty && !m.hasBalance && m.tails.isEmpty && !unreadAmount) {
      return const NotMoney();
    }
    final done = m.has(_done);
    if (m.isCode) return const NotMoney();
    // With a payment in it too, it is asked about, and never made a draft.
    final advert = !done && m.tails.isEmpty && _advert.hasMatch(m.all);
    final statement = !done && m.has(_statement);
    if (!happened && (advert && !m.has(_paidAmount) || statement)) {
      return const NotMoney();
    }
    // A friend's text.
    if (!done &&
        m.tails.isEmpty &&
        !m.has(_bankWord) &&
        !_isBusiness(sender ?? '')) {
      return const NotMoney();
    }

    final day = m.dayOr(context.today);
    final amount = m.amounts.length == 1 ? m.amounts.single : null;
    final account = _account(m, context, sender);
    UnclearMessage ask(ReviewReason reason, [MessageKind? kind]) =>
        UnclearMessage(
          reason: reason,
          day: day,
          kind: kind,
          amount: amount,
          accountId: account?.id,
        );

    if (m.has(_reversal)) return ask(ReviewReason.reversal);
    if (m.has(_rejected)) {
      if (_taken.hasMatch(m.words.replaceAll(_notTaken, ''))) {
        return ask(ReviewReason.rejectedButTaken);
      }
      // Money that came back after a failed payment.
      return m.has(_refund) && m.has(_moneyIn)
          ? ask(ReviewReason.kind)
          : const NotMoney();
    }
    final kind =
        advert || statement || m.has(_future) || m.has(_doubt)
        ? null
        : _kind(m);
    // Only a balance or a limit: nothing moved.
    if (m.amounts.isEmpty && m.hasBalance && kind == null && !unreadAmount) {
      return const NotMoney();
    }
    if (amount == null) return ask(ReviewReason.amount, kind);
    if (kind == null) return ask(ReviewReason.kind);
    // Which Account paid the card off is never in the message.
    if (account == null || kind == MessageKind.cardPayment) {
      return ask(ReviewReason.account, kind);
    }
    // Only an Expense can be in another currency than its Account's.
    if (kind != MessageKind.expense && amount.currency != account.currency) {
      return ask(ReviewReason.currency, kind);
    }
    final title = m.shop(kind);
    return MessageDraft(
      kind: kind,
      amount: amount,
      accountId: account.id,
      day: day,
      title: title,
      categoryId: RuleQuickEntryParser.categoryOf(title, context),
    );
  }

  /// A name, or a short code such as 19555. A friend has a phone number.
  static bool _isBusiness(String sender) =>
      sender.contains(RegExp('[$_letter]')) ||
      RegExp(r'^\d{3,6}$').hasMatch(sender.trim());

  static MessageKind? _kind(_Message m) {
    if (m.has(_otherMove)) return null;
    if (m.has(_withdrawal)) return MessageKind.withdrawal;
    if (m.has(_refund)) {
      return m.has(_debited) ? null : MessageKind.refund;
    }
    if (m.has(_cardPayment)) return MessageKind.cardPayment;
    final moneyIn = m.has(_moneyIn), moneyOut = m.has(_moneyOut);
    if (m.has(_transfer)) {
      if (moneyIn == moneyOut) return null;
      return moneyIn ? MessageKind.transferIn : MessageKind.transferOut;
    }
    if (m.has(_salary)) return moneyOut ? null : MessageKind.income;
    if (moneyIn) return null;
    return m.has(_purchase) ||
            m.has(_debit) && m.shop(MessageKind.expense).isNotEmpty
        ? MessageKind.expense
        : null;
  }

  /// The one Account the message fits: by its card's digits, or with none in
  /// it by the sender's name. Two cards or Accounts in it are never sorted out.
  static ParserAccount? _account(
    _Message m,
    QuickEntryContext context,
    String? sender,
  ) {
    if (m.tails.length > 1) return null;
    Set<String> wordsOf(String name) =>
        normaliseKeyword(name).split(' ').where((w) => w.isNotEmpty).toSet();
    final from = wordsOf(sender ?? '');
    final fits = [
      for (final a in context.accounts)
        if (m.tails.isNotEmpty
            ? a.last4s.any(m.tails.contains)
            // Any word in common, so that "CIB" and "CIB Credit" both fit
            // "CIB Mobile Banking" and neither is guessed.
            : a.names.map(wordsOf).any((name) => name.any(from.contains)))
          a,
    ];
    if (fits.length != 1) return null;
    // "CIB" for an Account "CIB Savings", or "CIB Mobile Banking" for "CIB",
    // but not "Nile Bank" for "Delta Bank".
    return m.tails.isNotEmpty ||
            fits.single.names
                .map(wordsOf)
                .any((name) => name.containsAll(from) || from.containsAll(name))
        ? fits.single
        : null;
  }
}
