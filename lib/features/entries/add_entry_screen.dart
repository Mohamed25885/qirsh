import 'package:drift/drift.dart' show Value;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/time_zones.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/format_day.dart';
import '../../core/motion/motion.dart';
import '../../core/save_or_show_error.dart';
import '../../core/format_money.dart';
import '../../core/widgets/account_field_row.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../data/review_items_repository.dart';
import '../../data/reading_jobs_repository.dart';
import '../../domain/default_title.dart';
import '../../domain/entry.dart';
import '../../domain/account.dart';
import '../../domain/bill_split.dart';
import '../../domain/calendar_day.dart';
import '../../domain/coverage.dart';
import '../../domain/local_time.dart';
import '../../domain/message_reader.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../../domain/trip.dart';
import '../../domain/receipt_reading.dart';
import '../../domain/receipt_rules.dart';
import '../goals/goal_widgets.dart';
import '../goals/goals_providers.dart';
import '../reading/model_reading.dart';
import '../reading/read_from_note.dart';
import '../inbox/inbox_providers.dart';
import '../split/split_screen.dart';
import '../trips/trip_rows.dart';
import '../trips/trips_providers.dart';
import 'category_display.dart';
import 'coverage_tile.dart';
import 'debit_card_chips.dart';
import 'entries_providers.dart';
import 'foreign_spend.dart';
import 'suggested_currency.dart';
import 'local_time_row.dart';
import 'rate_dialog.dart';
import 'tags_section.dart';
import 'title_fields.dart';

/// What the form is adding. A Card Payment is a Transfer whose destination is
/// a Credit Card, so it has no kind of its own (ADR 0016).
enum _Kind { expense, income, refund, transfer, exchange }

/// A side of a Transfer.
enum _Side { from, to }

/// The Add Entry form (Add Expense in theme.md): the amount first, then the
/// kind of Entry (Expense, Income, Refund, Transfer or Exchange), which
/// titles the screen, the Category grid, the Account and the Paid Date. An
/// amount in a foreign currency also shows its Day's Rate (ADR 0017).
class AddEntryScreen extends ConsumerStatefulWidget {
  const AddEntryScreen({
    super.key,
    required this.account,
    this.payCard,
    this.startAsTransfer = false,
    this.moveTo,
    this.moveAmount,
    this.moveTitle,
    this.review,
    this.read,
  });

  /// With [startAsTransfer]: where the money goes, how much arrives and what
  /// the Entry is called ("Put money in" on a Goal). It opens as an Exchange
  /// when [moveTo] is in another currency than [account], and from External
  /// when it is [account] itself.
  final Account? moveTo;
  final Money? moveAmount;
  final String? moveTitle;

  /// A Review Item to add as an Entry (ADR 0052): the form starts with what
  /// its message said, and saving it settles the item.
  final ReviewItem? review;

  /// A receipt that couldn't be read completely (ADR 0061): the form starts
  /// with what was read, and saving it settles the job.
  final ReadingJob? read;

  /// Opens on Transfer, from [account] ("Move money" on an Account that
  /// can't be deleted yet).
  final bool startAsTransfer;

  /// The Account the Expense is paid from at first; the user can pick any
  /// other. The amount is in the chosen Account's currency, unless the user
  /// picked another for an Expense (ADR 0025).
  final Account account;

  /// A Credit Card to pay: the form opens as a Card Payment of what it owes
  /// (an "I paid" from Upcoming).
  final AccountBalance? payCard;

  @override
  ConsumerState<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends ConsumerState<AddEntryScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = HeroAmountController();
  final _received = TextEditingController();
  final _fee = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();
  _Kind _kind = _Kind.expense;

  /// Where the money is paid from, or arrives (Income, Refund), or leaves a
  /// Transfer. Ignored by a Transfer from External.
  late Account _account = widget.account;
  Account? _toAccount;

  /// The side of a Transfer that is External, if any. One field, so both
  /// sides can never be External.
  _Side? _external;
  bool get _fromExternal => _external == _Side.from;

  /// The Expense a Refund is linked to, if any.
  ExpenseSummary? _linked;
  String? _categoryId;

  /// The currency the user picked for an Expense, kept when they then pick an
  /// Account in another one (ADR 0025). Null follows the Account.
  String? _spendCurrency;

  /// Where the user is, when that isn't home (ADR 0012).
  SuggestedCurrency? _away;

  /// Whether the currency is still the suggested one, not one the user chose.
  bool _suggested = false;
  final _foreign = ForeignSpend();
  Set<String> _tagIds = {};

  /// The Trip the user picked; until then it is the one of the Paid Date.
  Value<String?> _trip = const Value.absent();
  bool _oneOff = false;
  Coverage? _coverage;

  /// The Debit Card an Expense was paid with, if picked. Cleared when the
  /// Account changes.
  String? _debitCardId;

  /// A rate the user typed, and the currency and day it was typed for: it
  /// stops applying when either changes.
  Rate? _typedRate;
  String? _typedFor;

  bool _saving = false;

  /// What the split this form started was opened with; null when none was.
  String? _splitFrom;
  late final DateTime _openedAt = ref.read(clockProvider)();

  /// The Paid Date and Local Time the user set; null follows the phone.
  LocalMoment? _edited;

  LocalMoment _onPhone(String? zone) => momentOnPhone(_openedAt, zone);
  LocalMoment get _moment =>
      _edited ?? _onPhone(ref.read(phoneZoneProvider).value);

  @override
  void initState() {
    super.initState();
    if (widget.startAsTransfer) {
      _kind = _Kind.transfer;
      _title.text = widget.moveTitle ?? '';
      final to = widget.moveTo;
      _toAccount = to;
      if (to?.id == _account.id) _external = _Side.from;
      if (to != null && to.currency != _account.currency) {
        _kind = _Kind.exchange;
      }
      if (widget.moveAmount case final amount?) {
        (_kind == _Kind.exchange ? _received : _amount).text = ref.amountText(
          amount,
        );
      }
    }
    if (widget.review case final item?) return _fill(item);
    if (widget.read case final job?) return _fillRead(job.draft);
    final card = widget.payCard;
    if (card == null) {
      if (_kind == _Kind.expense) _suggestCurrency();
      return;
    }
    _kind = _Kind.transfer;
    _toAccount = card.account;
    _amount.text = ref.amountText(-card.balance);
    // Paid from an Account in the card's currency, else from External.
    final from = (ref.read(balancesProvider).value ?? [])
        .where(
          (b) =>
              b.account.type != AccountType.creditCard &&
              b.account.currency == card.account.currency,
        )
        .firstOrNull;
    if (from != null) {
      _account = from.account;
    } else {
      _account = card.account;
      _external = _Side.from;
    }
  }

  /// Starts with what a Bank Message said for certain.
  void _fill(ReviewItem item) {
    // Where it didn't, what the on-device model suggests (ADR 0063).
    final suggestion = item.suggestion;
    // Before both, what the user said it was last time (ADR 0066).
    final last = ref.read(bankWordingsProvider).value?[item.wording];
    final kind =
        (last != null && last.matches > 0 ? last.kind : null) ??
        item.kind ??
        suggestion?.kind;
    _title.text = suggestion?.title ?? '';
    _kind = switch (kind) {
      null || MessageKind.expense => _Kind.expense,
      MessageKind.income => _Kind.income,
      MessageKind.refund => _Kind.refund,
      _ => _Kind.transfer,
    };
    if (_kind == _Kind.transfer) {
      final others = (ref.read(balancesProvider).value ?? []).where(
        (b) => b.account.id != _account.id &&
            b.account.currency == _account.currency,
      );
      switch (kind) {
        case MessageKind.withdrawal:
          final cash = others.where((b) => b.account.isDefault).firstOrNull;
          _toAccount = cash?.account;
          if (cash == null) _external = _Side.to;
        case MessageKind.transferOut:
          _external = _Side.to;
        case MessageKind.cardPayment
            when _account.type != AccountType.creditCard:
          // Paid from here, to a card the message didn't match.
          _external = _Side.to;
        default:
          // It came into this Account; where from is the user's to say.
          _toAccount = _account;
          _external = _Side.from;
      }
    }
    if (item.money ?? suggestion?.amount case final amount?) {
      _fillAmount(amount);
    }
    _edited = LocalMoment(
      CalendarDay.parse(item.day),
      LocalTime.tryParse(item.localTime, item.timeZone),
    );
  }

  void _fillAmount(Money amount) {
    if (amount.currency == _account.currency) {
      _spendCurrency = null;
      _amount.text = ref.amountText(amount);
    } else if (_kind == _Kind.expense) {
      _amount.text = ref.amountText(amount);
      _useCurrency(amount.currency);
    }
  }

  /// Takes over one thing the on-device model read otherwise.
  void _pickRead(ReceiptDraft part) => setState(() {
    if (part.amount case final amount?) _fillAmount(amount);
    if (part.title case final title?) _title.text = title;
    if (part.day case final day?) _edited = LocalMoment(day, null);
  });

  void _fillRead(ReceiptDraft draft) {
    if (draft.amount case final amount?) {
      _fillAmount(amount);
    } else if (draft.currency case final read? when read != _account.currency) {
      _useCurrency(read);
    }
    _title.text = draft.title ?? '';
    _description.text = draft.description ?? '';
    if (draft.day case final day?) _edited = LocalMoment(day, draft.time);
  }

  bool _titled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Paying a card from Upcoming is one tap away: it is already titled.
    if (!_titled && widget.payCard != null) {
      _title.text = defaultTitle(type: EntryType.cardPayment, tr: context.tr);
    }
    _titled = true;
  }

  @override
  void dispose() {
    _amount.dispose();
    _received.dispose();
    _fee.dispose();
    _foreign.dispose();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Checked here as well as on the button: a second tap can arrive before
    // the disabled button is drawn.
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(entriesRepositoryProvider);
    final accounts = ref.read(allBalancesProvider).value ?? [];
    final to = _kind == _Kind.exchange ? _exchangeTo(accounts) : _to(accounts);
    final from = _fromExternal ? null : _account;
    final currency = _currency(to);
    final amount = ref.parseMoney(_amount.text, currency)!;
    final LocalMoment(:day, :time) = _moment;
    final foreign = _foreignKey(currency, day);
    final ledger = foreign?.to ?? currency;
    final home = ref.read(settingsProvider).value?.defaultCurrency;
    // The validator has accepted whatever is typed as the Fee, so a typed one
    // is never null here and is never dropped.
    final fee =
        _kind == _Kind.exchange &&
            !_account.type.onlyMoves &&
            _fee.text.trim().isNotEmpty
        ? _feeAmount(currency)!
        : null;
    // Only a rate the user typed is passed on; otherwise the repository uses
    // the rate it fetched for this day, which the form is showing.
    final typed = _typedFor == _rateKey(ledger, day) && home != null
        ? DayRate(_typedRate!, home, RateKind.manual)
        : null;
    // An Exchange may leave its Title empty: it is then named by its kind.
    final title = _title.text.trim().isEmpty && _kind == _Kind.exchange
        ? defaultTitle(type: EntryType.exchange, tr: context.tr)
        : _title.text;
    final trips = ref.read(tripsProvider).value ?? [];
    final feeTitle = defaultTitle(
      type: EntryType.expense,
      fee: true,
      tr: context.tr,
    );
    final description = _description.text;
    final settle = _settling();
    final saved = await saveOrShowError(
      context,
      () => switch (_kind) {
        _Kind.expense => repo.logExpense(
          title: title,
          description: description,
          accountId: _account.id,
          amount: amount,
          categoryId: _categoryId!,
          paidDate: day,
          localTime: time,
          trip: _trip,
          dayRate: typed,
          conversion: foreign == null ? null : _foreign.typed(foreign),
          fee: foreign == null ? null : _foreign.feeAmount(ref, foreign.to),
          feeTitle: context.tr('foreignFee'),
          tagIds: _tagIds,
          coverage: _coverage,
          oneOff:
              _oneOff && canBeOneOff(trips, _tripOf(trips, day), day),
          // Only a card of the Account still picked.
          debitCardId: liveCardId(ref, _account.id, _debitCardId),
        ),
        _Kind.income => repo.logIncome(
          title: title,
          description: description,
          accountId: _account.id,
          amount: amount,
          paidDate: day,
          localTime: time,
          trip: _trip,
          dayRate: typed,
          tagIds: _tagIds,
        ),
        _Kind.refund => repo.logRefund(
          title: title,
          description: description,
          accountId: _account.id,
          amount: amount,
          paidDate: day,
          localTime: time,
          trip: _trip,
          refundOfEntryId: _linked?.id,
          categoryId: _linked == null ? _categoryId : null,
          dayRate: typed,
          tagIds: _tagIds,
        ),
        _Kind.exchange => repo.logExchange(
          title: title,
          description: description,
          feeTitle: feeTitle,
          fromAccountId: _account.id,
          toAccountId: to!.id,
          sent: amount,
          received: ref.parseMoney(_received.text, to.currency)!,
          paidDate: day,
          localTime: time,
          trip: _trip,
          fee: fee,
          // Typed for the Fee: the Exchange itself needs no rate.
          feeRate: typed,
          tagIds: _tagIds,
        ),
        // Into a Credit Card it is a Card Payment (ADR 0016).
        _Kind.transfer when to?.type == AccountType.creditCard =>
          repo.logCardPayment(
            title: title,
            description: description,
            cardId: to!.id,
            fromAccountId: from?.id,
            amount: amount,
            paidDate: day,
            localTime: time,
            trip: _trip,
            dayRate: typed,
            tagIds: _tagIds,
          ),
        _Kind.transfer => repo.logTransfer(
          title: title,
          description: description,
          fromAccountId: from?.id,
          toAccountId: to?.id,
          amount: amount,
          paidDate: day,
          localTime: time,
          trip: _trip,
          dayRate: typed,
          tagIds: _tagIds,
        ),
      },
    );
    // Also when the user left meanwhile, or it could be added a second time.
    if (saved) await settle();
    if (!mounted) return;
    if (saved) {
      // Its unfinished split is this same bill.
      if (_splitFrom != null) {
        await ref.read(billDraftRepositoryProvider).discard();
        if (!mounted) return;
      }
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  /// Splits this Expense's bill with others (ADR 0034). A typed amount is what
  /// was paid, so it is one Dish with nothing on top. Once the split is saved,
  /// the form is done: saving it too would count the bill twice.
  Future<void> _splitBill() async {
    if (_saving) return;
    setState(() => _saving = true);
    final currency = _currency(null);
    final title = _title.text.trim();
    final paid = ref.parseMoney(_amount.text, currency)?.minorUnits ?? 0;
    final from = formSplit(
      BillSplit.start(currency: currency, day: _moment.day).copyWith(
        title: title,
        account: () => _account.id,
        category: _categoryId,
        description: _description.text,
        tags: _tagIds,
        trip: _trip.present ? _trip.value ?? '' : null,
        source: widget.read?.id ?? widget.review?.id,
      ),
      paid,
      name: title.isEmpty ? context.tr('sharedBill') : title,
      rest: widget.read == null ? null : context.tr('splitRest'),
    );
    final settle = _settling();
    final saved = await openFormSplit(context, ref, from, before: _splitFrom);
    if (saved == true) await settle();
    if (!mounted) return;
    if (saved == true) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      if (saved != null) _splitFrom = from.toJson();
    });
  }

  /// What the message of [item] turned out to mean, or null when no message
  /// could: money between two Accounts of the user's own, or not about the
  /// Account it named.
  MessageKind? _meant(ReviewItem item) {
    final accounts = ref.read(balancesProvider).value ?? [];
    final to = _kind == _Kind.transfer ? _to(accounts) : null;
    final (kind, about) = switch (_kind) {
      _Kind.expense => (MessageKind.expense, _account),
      _Kind.income => (MessageKind.income, _account),
      _Kind.refund => (MessageKind.refund, _account),
      _Kind.exchange => (null, null),
      _Kind.transfer when _fromExternal => (
        to?.type == AccountType.creditCard && item.accountId == to?.id
            ? MessageKind.cardPayment
            : MessageKind.transferIn,
        to,
      ),
      _Kind.transfer when to == null => (MessageKind.transferOut, _account),
      _Kind.transfer when to!.type == AccountType.creditCard => (
        // Only one that names the card says which card was paid.
        item.accountId == to.id ? MessageKind.cardPayment : null,
        to,
      ),
      _Kind.transfer when to!.isDefault => (MessageKind.withdrawal, _account),
      _Kind.transfer => (null, null),
    };
    return item.accountId == null || item.accountId == about?.id ? kind : null;
  }

  /// Settles what this form was opened from, once it is an Entry.
  Future<void> Function() _settling() {
    final reviews = ref.read(reviewItemsRepositoryProvider);
    final jobs = ref.read(readingJobsRepositoryProvider);
    final answers = ref.read(savedAnswersRepositoryProvider);
    final review = widget.review, read = widget.read;
    final meant = review == null ? null : _meant(review);
    return () async {
      if (review?.wording case final wording?) {
        await (meant == null
            ? answers.doubtWording(wording)
            : answers.rememberWording(
                wording,
                meant,
                accountId: review!.accountId,
              ));
      }
      if (review != null) await reviews.remove(review.id);
      if (read != null) await jobs.remove(read.id);
    };
  }

  /// A Transfer's destination: External (null), or the chosen Account, or
  /// the first one it can go to. A Goal is only ever chosen, never a default.
  Account? _to(List<AccountBalance> accounts) {
    if (_kind == _Kind.transfer && _external == _Side.to) return null;
    final options = _toOptions(accounts);
    return options.where((a) => a.id == _toAccount?.id).firstOrNull ??
        options.where((a) => !a.type.onlyMoves).firstOrNull;
  }

  /// Accounts a Transfer can go to (not the source, and in its currency), or
  /// an Exchange (in another currency).
  List<Account> _toOptions(List<AccountBalance> accounts) => [
    for (final b in accounts)
      if (_kind == _Kind.exchange
          ? b.account.currency != _account.currency
          : _fromExternal ||
                (b.account.id != _account.id &&
                    b.account.currency == _account.currency))
        b.account,
    // An Exchange's destination that is a new wallet, not yet saved.
    if (_kind == _Kind.exchange &&
        _toAccount != null &&
        _toAccount!.currency != _account.currency &&
        !accounts.any((b) => b.account.id == _toAccount!.id))
      _toAccount!,
  ];

  /// An Exchange's destination: the chosen Account if it is in another
  /// currency than the source (it may be a new Cash Wallet that hasn't reached
  /// the list yet), or the first one it can go to.
  Account? _exchangeTo(List<AccountBalance> accounts) {
    final chosen = _toAccount;
    if (chosen != null && chosen.currency != _account.currency) {
      return _toOptions(accounts).where((a) => a.id == chosen.id).firstOrNull ??
          chosen;
    }
    return _toOptions(accounts).where((a) => !a.type.onlyMoves).firstOrNull;
  }

  /// The Fee typed on an Exchange, in [currency]; null when none is typed or
  /// it isn't a valid amount (the field's validator reports that).
  Money? _feeAmount(String currency) => ref.parseMoney(_fee.text, currency);

  /// Whether a Day's Rate is needed: for an Entry in a foreign currency, and
  /// for an Exchange's Fee in one. A Transfer between two Accounts nets to
  /// nothing, so needs none, and an Exchange carries its own rate.
  /// A converted Expense needs one for its Account's currency, unless it was
  /// paid in the Default Currency: that rate says it already (ADR 0025).
  bool _needsRate(String? home, String currency, Money? fee, String? paidIn) {
    if (home == null || currency == home || paidIn == home) return false;
    return switch (_kind) {
      _Kind.exchange => fee != null,
      _Kind.transfer => _external != null,
      _ => true,
    };
  }

  /// Starts a new Expense in the currency of where the user is, unless they
  /// have begun filling it in.
  Future<void> _suggestCurrency() async {
    final away = await suggestCurrency(ref);
    if (away == null || !mounted) return;
    setState(() => _away = away);
    if (_canSuggest) await _useCurrency(away.currency, suggested: true);
  }

  bool get _canSuggest =>
      _kind == _Kind.expense &&
      _spendCurrency == null &&
      _account.id == widget.account.id &&
      _amount.text.isEmpty;

  void _pickKind(_Kind kind) {
    setState(() {
      _kind = kind;
      // An Exchange has no External side.
      if (kind == _Kind.exchange) _external = null;
      // A Goal can't pay, earn or be refunded (ADR 0026).
      if (kind != _Kind.transfer &&
          kind != _Kind.exchange &&
          _account.type.onlyMoves) {
        _account =
            ref.read(homeWalletProvider)?.account ??
            ref.read(balancesProvider).value?.firstOrNull?.account ??
            _account;
      }
      // Only an Expense starts in the currency of where the user is.
      if (kind != _Kind.expense && _suggested) {
        _account = widget.account;
        _spendCurrency = null;
        _suggested = false;
      }
    });
    if (kind == _Kind.expense) _suggestCurrency();
  }

  /// Turns a Transfer or an Exchange round. An Exchange's amounts go with
  /// their currencies; its Fee was in the one it left from.
  void _swap(Account to) => setState(() {
    final from = _account;
    switch (_external) {
      case _Side.from:
        _account = to;
        _external = _Side.to;
      case _Side.to:
        _toAccount = from;
        _external = _Side.from;
      case null:
        _account = to;
        _toAccount = from;
    }
    if (_kind == _Kind.exchange) {
      final sent = _amount.text;
      _amount.text = _received.text;
      _received.text = sent;
      _fee.clear();
    }
  });

  /// "In CIB" under a Goal in the AccountSheet.
  String? _goalNote(Account account) {
    if (!account.type.onlyMoves) return null;
    final parentId = (ref.read(goalsProvider).value ?? [])
        .where((g) => g.goal.accountId == account.id)
        .firstOrNull
        ?.goal
        .parentId;
    final parent = (ref.read(balancesProvider).value ?? [])
        .where((b) => b.account.id == parentId)
        .firstOrNull
        ?.account;
    return parent == null
        ? null
        : context.tr(
            'goalInAccount',
            args: [isolate(accountPickerName(context, parent))],
          );
  }

  static String _rateKey(String currency, CalendarDay day) => '$currency@$day';

  /// The conversion an Expense in [currency] needs to be paid from the chosen
  /// Account; null when that Account is in it.
  DayRateKey? _foreignKey(String currency, CalendarDay day) =>
      currency == _account.currency || _kind != _Kind.expense
      ? null
      : (from: currency, to: _account.currency, day: day);

  /// Picks any currency for the amount. An Expense on a Bank Account or Credit
  /// Card stays there and is converted (ADR 0025). Anything else is paid from
  /// that currency's Cash Wallet, which is created on save if this is the
  /// first time the currency is used.
  Future<void> _pickCurrency({required bool received}) async {
    final code = await showCurrencySheet(
      context,
      selected: received ? _toAccount?.currency : _currency(null),
    );
    if (code == null || !mounted) return;
    await _useCurrency(code, received: received);
  }

  Future<void> _useCurrency(
    String code, {
    bool received = false,
    bool suggested = false,
  }) async {
    if (!received &&
        _kind == _Kind.expense &&
        _account.type != AccountType.cashWallet) {
      setState(() {
        _spendCurrency = code;
        _suggested = suggested;
      });
      return;
    }
    // Nothing is written here: the wallet is created when the Entry is saved.
    final wallet = await ref
        .read(accountsRepositoryProvider)
        .pendingCashWallet(code);
    // The user may have started filling it in meanwhile.
    if (!mounted || suggested && !_canSuggest) return;
    setState(() {
      if (received) {
        if (code != _account.currency) _toAccount = wallet;
      } else {
        _spendCurrency = _kind == _Kind.expense ? code : null;
        _suggested = suggested;
        _account = wallet;
        _debitCardId = null;
        _linked = null;
      }
    });
  }

  Future<void> _typeRate(String currency, String home) async {
    final rate = await showRateDialog(context, currency: currency, home: home);
    if (rate == null) return;
    setState(() {
      _typedRate = rate;
      _typedFor = _rateKey(currency, _moment.day);
    });
  }

  /// The balance of [account] when the ledger has it; null for a pending
  /// Cash Wallet not saved yet.
  Money? _balanceOf(List<AccountBalance> accounts, Account account) =>
      accounts.where((b) => b.account.id == account.id).firstOrNull?.balance;

  AccountFieldRow _accountField({
    required Key key,
    required String caption,
    required Account account,
    required Money? balance,
    required VoidCallback onTap,
  }) => AccountFieldRow(
    key: key,
    caption: caption,
    icon: accountIcon(account.type),
    name: accountPickerName(context, account),
    balance: balance,
    owed: account.type.owesBelowZero,
    warn: balance != null && account.type.warnsBelowZero(balance),
    onTap: onTap,
  );

  AccountFieldRow _externalField({
    required Key key,
    required String caption,
    required VoidCallback onTap,
  }) => AccountFieldRow(
    key: key,
    caption: caption,
    icon: Icons.public,
    name: context.tr('external'),
    detail: context.tr('outsideAccounts'),
    onTap: onTap,
  );

  /// Opens the AccountSheet for an Expense, Income or Refund.
  Future<void> _pickSourceAccount(List<AccountBalance> accounts) async {
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(account: b.account, balance: b.balance),
      // A wallet picked for a new currency isn't in the list until it is
      // saved.
      if (accounts.every((b) => b.account.id != _account.id))
        AccountSheetEntry(account: _account),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _account.id,
    );
    if (picked == null || picked.isEmpty || picked == _account.id) return;
    final account = entries.firstWhere((e) => e.account.id == picked).account;
    if (!mounted) return;
    setState(() {
      _debitCardId = null;
      _account = account;
      _suggested = false;
      // Cash is paid in its own currency (ADR 0025).
      if (account.type == AccountType.cashWallet) _spendCurrency = null;
      // A Refund's Expense is in one currency.
      if (_linked?.amount.currency != account.currency) _linked = null;
    });
  }

  /// Opens the AccountSheet for the From side of a Transfer or Exchange.
  Future<void> _pickFromAccount(
    List<AccountBalance> accounts, {
    required Account? to,
    required bool exchange,
  }) async {
    // In a Transfer the other side can't be the same Account. An Exchange
    // changes its destination to fit whatever Account is picked here.
    final disabledId =
        _kind == _Kind.transfer && _external != _Side.to ? to?.id : null;
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(
          account: b.account,
          balance: b.balance,
          enabled: b.account.id != disabledId,
          note: b.account.id == disabledId
              ? context.tr('alreadyToSide')
              : _goalNote(b.account),
        ),
      if (accounts.every((b) => b.account.id != _account.id))
        AccountSheetEntry(
          account: _account,
          enabled: _account.id != disabledId,
          note: _account.id == disabledId ? context.tr('alreadyToSide') : null,
        ),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _fromExternal ? null : _account.id,
      includeExternal: !exchange,
      externalSelected: _fromExternal,
    );
    if (picked == null) return;
    if (!mounted) return;
    if (picked.isEmpty) {
      setState(() => _external = _Side.from);
      return;
    }
    final account = entries.firstWhere((e) => e.account.id == picked).account;
    setState(() {
      _account = account;
      if (_fromExternal) _external = null;
    });
  }

  /// Opens the AccountSheet for the To side of a Transfer or Exchange.
  Future<void> _pickToAccount(
    List<AccountBalance> accounts, {
    required Account? to,
    required bool exchange,
  }) async {
    final fromId = _fromExternal ? null : _account.id;
    final allowed = {for (final a in _toOptions(accounts)) a.id};
    final entries = [
      for (final b in accounts)
        AccountSheetEntry(
          account: b.account,
          balance: b.balance,
          enabled: allowed.contains(b.account.id),
          note: b.account.id == fromId
              ? context.tr('alreadyFromSide')
              : _goalNote(b.account),
        ),
      if (_toAccount != null &&
          accounts.every((b) => b.account.id != _toAccount!.id))
        AccountSheetEntry(
          account: _toAccount!,
          enabled: allowed.contains(_toAccount!.id),
        ),
    ];
    final picked = await showAccountSheet(
      context,
      entries: entries,
      selectedId: _external == _Side.to ? null : to?.id,
      // Never External to External, and never in an Exchange.
      includeExternal: !exchange && !_fromExternal,
      externalSelected: _external == _Side.to,
    );
    if (picked == null) return;
    if (!mounted) return;
    if (picked.isEmpty) {
      setState(() => _external = _Side.to);
      return;
    }
    final account = entries.firstWhere((e) => e.account.id == picked).account;
    setState(() {
      _toAccount = account;
      if (_external == _Side.to) _external = null;
    });
  }

  /// The currency of the amount: the Account's, or for a Transfer from
  /// External, the destination's.
  String _currency(Account? to) =>
      _kind == _Kind.transfer && _fromExternal && to != null
      ? to.currency
      : _kind == _Kind.expense
      ? _spendCurrency ?? _account.currency
      : _account.currency;

  Future<void> _pickExpense(String currency) async {
    final categories = ref.read(categoriesProvider).value ?? [];
    final picked = await showQirshSheet<Object>(
      context,
      title: context.tr('chooseExpense'),
      builder: (_) =>
          _ExpensePicker(currency: currency, categories: categories),
    );
    // A sheet closed by tapping outside picks nothing; "None" pops false.
    if (picked == null) return;
    setState(() => _linked = picked is ExpenseSummary ? picked : null);
  }

  Future<void> _addCategory() async {
    final id = await addCategoryDialog(context, ref);
    if (id != null && mounted) setState(() => _categoryId = id);
  }

  /// What an Exchange worked out to, once both amounts are typed.
  Widget _impliedTile(BuildContext context, Account? to, Money? sent) {
    final received = to == null
        ? null
        : ref.parseMoney(_received.text, to.currency);
    return NavRow(
      key: const Key('impliedRate'),
      title: context.tr('impliedRate'),
      subtitle: sent == null || received == null
          ? null
          : rateLine(
              sent.currency,
              Rate.implied(sent, received),
              received.currency,
              digits: ref.digits,
            ),
      chevron: false,
    );
  }

  String? _tripOf(List<Trip> trips, CalendarDay day) {
    if (_trip.present) return _trip.value;
    // A linked Refund goes where its Expense went (ADR 0045).
    final linked = _kind == _Kind.refund ? _linked : null;
    if (linked == null) return tripOn(trips, day)?.id;
    return (ref.watch(entryItemsProvider).value ?? [])
        .where((e) => e.id == linked.id)
        .firstOrNull
        ?.tripId;
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripsProvider).value ?? [];
    final categories = ref.watch(categoriesProvider).value ?? [];
    _categoryId ??= categories.firstOrNull?.id;
    final theme = Theme.of(context);
    final transfer = _kind == _Kind.transfer;
    final exchange = _kind == _Kind.exchange;
    // Only a Transfer or an Exchange sees the Goals. Both are kept loaded, so
    // changing the kind has them at once.
    final everyday = ref.watch(balancesProvider).value ?? [];
    final all = ref.watch(allBalancesProvider).value ?? [];
    final accounts = transfer || exchange ? all : everyday;
    final to = transfer
        ? _to(accounts)
        : exchange
        ? _exchangeTo(accounts)
        : null;
    final currency = _currency(to);
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final now = _onPhone(ref.watch(phoneZoneProvider).value);
    final moment = _edited ?? now;
    final day = moment.day;
    // An Entry in a foreign currency is converted with its Day's Rate, and so
    // is an Exchange's Fee.
    final fee = exchange && !_account.type.onlyMoves
        ? _feeAmount(currency)
        : null;
    final foreign = _foreignKey(currency, day);
    // What the Account is charged in, and so what the Entry is stored in.
    final ledger = foreign?.to ?? currency;
    final needsRate = _needsRate(
      home,
      ledger,
      fee,
      foreign == null ? null : currency,
    );
    final lookup = needsRate
        ? ref.watch(dayRateProvider((from: ledger, to: home!, day: day)))
        : null;
    final typed = _typedFor == _rateKey(ledger, day) ? _typedRate : null;
    final shownRate = !needsRate
        ? null
        : typed != null
        ? DayRate(typed, home!, RateKind.manual)
        : lookup?.value;
    final amountMoney = ref.parseMoney(_amount.text, currency);
    final conversion = foreign == null
        ? null
        : _foreign.watchRate(ref, foreign);
    final charged = foreign == null
        ? amountMoney
        : conversion == null || amountMoney == null
        ? null
        : conversion.rate.convert(amountMoney, foreign.to);
    final showCategories =
        _kind == _Kind.expense || (_kind == _Kind.refund && _linked == null);

    // What a move does to the Goals it touches.
    final received = to == null
        ? null
        : exchange
        ? ref.parseMoney(_received.text, to.currency)
        : amountMoney;
    final goalNotes = [
      if (transfer || exchange)
        for (final goal in ref.watch(goalProgressProvider)) ...[
          if (amountMoney != null &&
              !_fromExternal &&
              goal.goal.accountId == _account.id)
            GoalMoveNote(progress: goal, change: -amountMoney, paid: day),
          if (received != null && goal.goal.accountId == to?.id)
            GoalMoveNote(progress: goal, change: received, paid: day),
        ],
    ];

    final linked = _linked;
    final linkedCategory = linked == null
        ? null
        : _category(categories, linked.categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('addTitle.${_kind.name}'))),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              // Not a lazy ListView: a field scrolled out of view must stay
              // built, or the Form would skip validating it.
              // It fades out above the pinned Save.
              child: BottomFade(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.read case final job?)
                        ReadFromNote(
                          job.id,
                          text: context.tr(
                            job.state == ReadingState.nothing
                                ? 'reading.nothingTitle'
                                : job.draft.other != null
                                ? 'reading.differsBody'
                                : 'scan.partial',
                          ),
                        ),
                      if (widget.read case final job?
                          when job.draft.other != null)
                        ModelReading(
                          job.draft,
                          money: (amount) => moneyLine(
                            amount,
                            context.locale.toString(),
                            arabicIndic: ref.arabicIndic,
                            marks: ref.marks,
                          ),
                          day: (d) => formatDay(
                            DateTime(d.year, d.month, d.day),
                            context.locale.toString(),
                            arabicIndicDigits: ref.arabicIndic,
                          ),
                          takes: (amount) =>
                              _kind == _Kind.expense ||
                              amount.currency == _account.currency,
                          onPicked: _pickRead,
                        ),
                      // The canvas has no AMOUNT caption; an Exchange still
                      // says which side this is.
                      if (exchange) SectionCaption(context.tr('sent')),
                      // The amount comes first, huge, after its currency.
                      // Tapping the currency picks another (and its Cash
                      // Wallet). A Transfer's and an Exchange's currency comes
                      // from their Accounts.
                      HeroAmountField(
                        key: const Key('amount'),
                        controller: _amount,
                        currency: currency,
                        currencyKey: transfer || exchange
                            ? null
                            : const Key('currencyPill'),
                        onCurrency: transfer || exchange
                            ? null
                            : () => _pickCurrency(received: false),
                        hintText: ref.digits('0'),
                        onChanged: (_) => setState(() {}),
                      ),
                      if (widget.read?.draft.amount == null &&
                          widget.read != null &&
                          _amount.text.isEmpty)
                        Text(
                          context.tr('scan.noTotal'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (_kind == _Kind.expense && _away != null)
                        AwayCurrencies(
                          _away!,
                          home: home,
                          selected: currency,
                          onPicked: _useCurrency,
                        ),
                      if (foreign != null)
                        ForeignSpendCard(
                          spend: _foreign,
                          amount: amountMoney,
                          rateKey: foreign,
                          account: _account,
                          onChanged: () => setState(() {}),
                        ),
                      const SizedBox(height: 12),
                      // Expense / Income / Refund / Transfer / Exchange: one
                      // row that scrolls sideways on a small phone, never wraps.
                      ChipRow(
                        inset: 16,
                        children: [
                          for (final kind in _Kind.values)
                            ChoiceChip(
                              key: Key('kind.${kind.name}'),
                              label: Text(context.tr('kind.${kind.name}')),
                              selected: _kind == kind,
                              showCheckmark: false,
                              onSelected: (_) => _pickKind(kind),
                            ),
                        ],
                      ),
                      TitleFields(
                        title: _title,
                        description: _description,
                        titleRequired: !exchange,
                        titleHint: exchange
                            ? context.tr('kind.exchange')
                            : null,
                      ),
                      // The Category grid folds away for an Income.
                      Fold(
                        show: showCategories,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionCaption(context.tr('category')),
                            // Blocks Save with a plain message when there is no
                            // Category to give the Expense or Refund.
                            FormField<String>(
                              validator: (_) => _categoryId == null
                                  ? context.tr('categoryRequired')
                                  : null,
                              builder: (field) => field.hasError
                                  ? Text(
                                      field.errorText!,
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            CategoryGrid(
                              categories: [
                                for (final c in categories)
                                  categoryChoice(context, c),
                              ],
                              selected: _categoryId,
                              onSelected: (id) =>
                                  setState(() => _categoryId = id),
                              onAdd: _addCategory,
                            ),
                          ],
                        ),
                      ),
                      if (!transfer && !exchange) ...[
                        _accountField(
                          key: const Key('accountField'),
                          caption: context.tr('account'),
                          account: _account,
                          balance: _balanceOf(accounts, _account),
                          onTap: () => _pickSourceAccount(accounts),
                        ),
                        if (_kind == _Kind.expense)
                          DebitCardChips(
                            accountId: _account.id,
                            selectedId: _debitCardId,
                            onChanged: (id) =>
                                setState(() => _debitCardId = id),
                          ),
                      ] else ...[
                        if (_fromExternal)
                          _externalField(
                            key: const Key('fromAccountField'),
                            caption: context.tr('from'),
                            onTap: () => _pickFromAccount(
                              accounts,
                              to: to,
                              exchange: exchange,
                            ),
                          )
                        else
                          _accountField(
                            key: const Key('fromAccountField'),
                            caption: context.tr('from'),
                            account: _account,
                            balance: _balanceOf(accounts, _account),
                            onTap: () => _pickFromAccount(
                              accounts,
                              to: to,
                              exchange: exchange,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Center(
                            child: IconButton.outlined(
                              key: const Key('swapAccounts'),
                              tooltip: context.tr('swapAccounts'),
                              color: theme.colorScheme.primary,
                              icon: const Icon(Icons.swap_vert, size: 20),
                              onPressed: _external == _Side.to
                                  ? () => _swap(_account)
                                  : to == null
                                  ? null
                                  : () => _swap(to),
                            ),
                          ),
                        ),
                        if (_external == _Side.to)
                          _externalField(
                            key: const Key('toAccountField'),
                            caption: context.tr('to'),
                            onTap: () => _pickToAccount(
                              accounts,
                              to: to,
                              exchange: exchange,
                            ),
                          )
                        else if (to == null)
                          AccountFieldRow(
                            key: const Key('toAccountField'),
                            caption: context.tr('to'),
                            icon: Icons.account_balance_outlined,
                            name: context.tr('chooseAccount'),
                            onTap: () => _pickToAccount(
                              accounts,
                              to: to,
                              exchange: exchange,
                            ),
                          )
                        else
                          _accountField(
                            key: const Key('toAccountField'),
                            caption: context.tr('to'),
                            account: to,
                            balance: _balanceOf(accounts, to),
                            onTap: () => _pickToAccount(
                              accounts,
                              to: to,
                              exchange: exchange,
                            ),
                          ),
                        if (exchange) ...[
                          CaptionedField(
                            caption: context.tr('received'),
                            child: Row(
                              textDirection: TextDirection.ltr,
                              children: [
                                ActionChip(
                                  key: const Key('receivedCurrencyPill'),
                                  label: Text(
                                    to?.currency ??
                                        context.tr('chooseCurrency'),
                                  ),
                                  shape: const StadiumBorder(),
                                  onPressed: () =>
                                      _pickCurrency(received: true),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: AmountRestyler(
                                    controller: _received,
                                    currency: to?.currency ?? currency,
                                    onRestyled: () => setState(() {}),
                                    child: TextFormField(
                                      key: const Key('received'),
                                      controller: _received,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      inputFormatters: [
                                        ref.moneyFormatter(
                                          to?.currency ?? currency,
                                        ),
                                      ],
                                      textDirection: TextDirection.ltr,
                                      textAlign: numberAlign(context),
                                      onChanged: (_) => setState(() {}),
                                      style: theme.textTheme.titleLarge,
                                      validator: (text) => to == null
                                          ? context.tr('chooseCurrency')
                                          : ref.parseMoney(
                                                  text ?? '',
                                                  to.currency,
                                                ) ==
                                                null
                                          ? context.tr('amountInvalid')
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // A Fee is an Expense, which a Goal can't pay.
                          if (!_account.type.onlyMoves)
                            CaptionedField(
                              caption: context.tr('fee'),
                              child: AmountRestyler(
                                controller: _fee,
                                currency: currency,
                                onRestyled: () => setState(() {}),
                                child: TextFormField(
                                  key: const Key('fee'),
                                  controller: _fee,
                                  onChanged: (_) => setState(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: [ref.moneyFormatter(currency)],
                                  textDirection: TextDirection.ltr,
                                  textAlign: numberAlign(context),
                                  decoration: InputDecoration(
                                    prefixText: '$currency ',
                                    hintText: ref.digits('0'),
                                  ),
                                  validator: (text) =>
                                      (text ?? '').trim().isEmpty ||
                                          ref.parseMoney(text!, currency) != null
                                      ? null
                                      : context.tr('amountInvalid'),
                                ),
                              ),
                            ),
                        ],
                        ...goalNotes,
                        // Nothing chosen is not the same as External.
                        FormField<String>(
                          validator: (_) =>
                              to == null && _external != _Side.to
                              ? context.tr('chooseAccount')
                              : null,
                          builder: (field) => field.hasError
                              ? Text(
                                  field.errorText!,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                      // Blocks Save when a foreign Entry has no rate yet.
                      FormField<String>(
                        validator: (_) =>
                            needsRate && shownRate == null ||
                                foreign != null && conversion == null
                            ? context.tr('rateRequired')
                            : null,
                        builder: (field) => field.hasError
                            ? Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      SectionCaption(context.tr('details')),
                      InsetGroupedRows(
                        children: [
                          if (_kind == _Kind.expense)
                            CoverageTile(
                              coverage: _coverage,
                              paidDate: day,
                              defaultUnit: categoryById(
                                categories,
                                _categoryId,
                              ).defaultCoverageUnit,
                              onChanged: (c) => setState(() => _coverage = c),
                            ),
                          if (_kind == _Kind.refund)
                            NavRow(
                              title: context.tr('refundOf'),
                              subtitleWidget: linked == null
                                  ? Text(context.tr('noLinkedExpense'))
                                  : Wrap(
                                      spacing: 8,
                                      children: [
                                        Text(
                                          categoryLabel(
                                            context,
                                            linkedCategory!,
                                          ),
                                        ),
                                        MoneyText(linked.amount),
                                      ],
                                    ),
                              onTap: () => _pickExpense(currency),
                            ),
                          if (needsRate)
                            DayRateTile(
                              currency: ledger,
                              home: home!,
                              loading: lookup!.isLoading && typed == null,
                              amount: exchange ? fee : charged,
                              rate: shownRate,
                              titleKey: exchange ? 'feeRate' : 'dayRate',
                              onTap: () => _typeRate(ledger, home),
                            ),
                          if (exchange) _impliedTile(context, to, amountMoney),
                          LocalTimeRow(
                            moment: moment,
                            now: now,
                            onChanged: (m) => setState(() => _edited = m),
                          ),
                          ...tripRows(
                            context,
                            trips: trips,
                            tripId: _tripOf(trips, day),
                            onTrip: (id) => setState(() => _trip = Value(id)),
                            oneOff: _oneOff,
                            onOneOff:
                                _kind == _Kind.expense &&
                                    canBeOneOff(trips, _tripOf(trips, day), day)
                                ? (on) => setState(() => _oneOff = on)
                                : null,
                          ),
                        ],
                      ),
                      TagsSection(
                        selected: _tagIds,
                        category:
                            (_kind == _Kind.expense || _kind == _Kind.income)
                            ? categoryById(categories, _categoryId)
                            : null,
                        onChanged: (ids) => setState(() => _tagIds = ids),
                      ),
                      const SizedBox(height: kBottomFade + 16),
                    ],
                  ),
                ),
              ),
            ),
            // Save stays in view, above the keyboard.
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  spacing: 10,
                  children: [
                    if (_kind == _Kind.expense)
                      Expanded(
                        child: PillButton(
                          key: const Key('splitThisBill'),
                          kind: PillKind.outlined,
                          label: context.tr('splitThisBill'),
                          onPressed: _saving ? null : _splitBill,
                        ),
                      ),
                    Expanded(
                      child: PillButton(
                        label: _foreign.saveLabel(
                          context,
                          ref,
                          foreign == null ? null : charged,
                        ),
                        onPressed: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Category _category(List<Category> categories, String id) =>
    categories.firstWhere((c) => c.id == id);

/// A bottom sheet of the latest Expenses to link a Refund to. It pops the
/// Expense picked, or false for "None".
class _ExpensePicker extends ConsumerWidget {
  const _ExpensePicker({required this.currency, required this.categories});

  final String currency;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(recentExpensesProvider(currency)).value ?? [];
    final locale = Localizations.localeOf(context).toLanguageTag();
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(context.tr('noLinkedExpense')),
            onTap: () => Navigator.of(context).pop(false),
          ),
          if (expenses.isEmpty) ListTile(title: Text(context.tr('noExpenses'))),
          for (final e in expenses) _expenseRow(context, ref, e, locale),
        ],
      ),
    );
  }

  Widget _expenseRow(
    BuildContext context,
    WidgetRef ref,
    ExpenseSummary e,
    String locale,
  ) {
    final category = _category(categories, e.categoryId);
    final day = formatDay(
      DateTime(e.paidDate.year, e.paidDate.month, e.paidDate.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    return InkWell(
      onTap: () => Navigator.of(context).pop(e),
      child: EntryRow(
        category: category.builtIn,
        style: category.look,
        title: '${categoryLabel(context, category)} \u00b7 $day',
        amount: e.amount,
      ),
    );
  }
}
