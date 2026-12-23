import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/account_sheet.dart';
import '../../data/database.dart';
import '../../data/merge_repository.dart';
import '../../domain/calendar_day.dart';
import '../../domain/hlc.dart';
import '../../domain/money.dart';
import '../entries/category_display.dart';

/// Says a [MergeRecord] in the user's words, for the Conflicts screen.
class ConflictText {
  ConflictText(
    this.context,
    this.ref, {
    required this.accounts,
    required this.categories,
    required this.tags,
  });

  final BuildContext context;
  final WidgetRef ref;

  /// Deleted ones too: a version may still name one.
  final Map<String, Account> accounts;
  final Map<String, Category> categories;
  final Map<String, Tag> tags;

  static const _kinds = {
    'app_settings': ('settings', Icons.settings_outlined),
    'accounts': ('account', Icons.credit_card_outlined),
    'debit_cards': ('debitCard', Icons.credit_card_outlined),
    'monthly_budgets': ('monthlyBudget', Icons.pie_chart_outline),
    'limits': ('conflictLimit', Icons.pie_chart_outline),
    'categories': ('category', Icons.category_outlined),
    'tags': ('tag', Icons.sell_outlined),
    'entries': ('details', Icons.receipt_long_outlined),
    'recurring_rules': ('conflictRule', Icons.repeat),
    'installment_plans': ('conflictPlan', Icons.calendar_month_outlined),
    'trips': ('trip', Icons.flight_outlined),
    'goals': ('goal', Icons.eco_outlined),
    'installment_fees': ('conflictFee', Icons.percent),
  };

  /// The caption of a column, where the value alone doesn't say what it is.
  static const _captions = {
    'default_currency': 'defaultCurrency',
    'display_currency': 'displayCurrency',
    'location_based_currency': 'locationBasedCurrency',
    'opening_balance': 'openingBalanceShort',
    'credit_limit': 'creditLimit',
    'statement_day': 'statementDay',
    'due_day': 'dueDay',
    'last4': 'last4',
    'description': 'description',
    'colour': 'colour',
    'icon': 'icon',
    'every': 'every',
    'local_time': 'time',
    'time_zone': 'timeZone',
    'start_date': 'startDate',
    'end_date': 'tripEnds',
    'ended_on': 'tripEndedOn',
    'daily_amount': 'dailyBudget',
    'first_due': 'conflictFirstDue',
    'request_date': 'planStart',
    'months': 'conflictMonths',
    'rate_bp': 'conflictRate',
    'target': 'goalTarget',
    'target_date': 'goalDate',
    'affordable': 'goalAffordableShort',
    'parent_id': 'goalParent',
  };

  IconData icon(MergeRecord r) =>
      _kinds[r.table]?.$2 ?? Icons.description_outlined;

  String kind(MergeRecord r) => r.table == 'entries'
      ? context.tr('kind.${r.row!['type']}')
      : context.tr(_kinds[r.table]?.$1 ?? 'details');

  /// The look of an Entry's Category, or of a Category itself.
  CategoryStyle? look(MergeRecord r) => switch (r.table) {
    'entries' => categories[r.row?['category_id']]?.look,
    'categories' => categories[r.id]?.look,
    _ => null,
  };

  /// What the record is called: "Dinner at Abou Tarek", "Visa ••4521".
  String title(RecordConflict c) {
    // A purged Entry has only its id left, so the other version names it.
    final r = c.here.row == null ? c.there : c.here;
    final row = r.row!;
    // A Goal has its Goal Account's name (ADR 0051).
    final account = switch (r.table) {
      'accounts' => accounts[r.id],
      'goals' => accounts[row['account_id']],
      _ => null,
    };
    if (account != null) return accountPickerName(context, account);
    final category = categories[r.table == 'limits' ? row['target_id'] : r.id];
    if (category != null) return categoryLabel(context, category);
    final tag = tags[r.table == 'limits' ? row['target_id'] : r.id];
    if (tag != null) return tag.name;
    return switch (row['title'] ?? row['name'] ?? row['label']) {
      final String name when name.isNotEmpty => name,
      _ => kind(r),
    };
  }

  /// "Deleted on this phone · edited in the Backup", or what kind it is.
  String summary(RecordConflict c) {
    if (c.here.deleted) return context.tr('deletedHere');
    if (c.there.deleted) return context.tr('deletedThere');
    final day = c.here.row!['paid_date'];
    if (day is String) return '${kind(c.here)} · ${_day(day)}';
    final here = _fields(c.here), there = _fields(c.there);
    final changed = {
      for (final column in {...here.keys, ...there.keys})
        if (here[column] != there[column])
          if (_caption(c.here.table, column) case final caption?)
            context.tr(caption),
    };
    // One is said; more would not fit, and both cards list them.
    return changed.length != 1
        ? kind(c.here)
        : '${kind(c.here)} · '
              '${context.tr('changedOnBoth', args: [changed.single])}';
  }

  /// The two versions' lines. An Entry always says its amount, Account and
  /// Category; beyond that, only what differs, so the eye finds it.
  ({List<String> here, List<String> there}) lines(RecordConflict c) {
    final here = _fields(c.here), there = _fields(c.there);
    final unsaid = _unsaid(c, here, there);
    List<String> of(MergeRecord r, Map<String, String> own) => [
      if (r.deleted) context.tr('versionDeleted'),
      if (!r.deleted)
        for (final column in {...here.keys, ...there.keys})
          if (_always.contains(column) ||
              here[column] != there[column] ||
              c.here.deleted != c.there.deleted)
            own[column] ?? _captioned(r.table, column, context.tr('none')),
      if (unsaid) context.tr('conflictOther'),
      _edited(r.hlc),
    ];
    return (here: of(c.here, here), there: of(c.there, there));
  }

  /// Whether the versions differ in something no line says, such as a Coverage
  /// or a reminder: without a word about it, two cards could look the same.
  bool _unsaid(
    RecordConflict c,
    Map<String, String> here,
    Map<String, String> there,
  ) => c.here.deleted || c.there.deleted
      ? false
      : c.here.row!.keys.any(
          (column) =>
              !MergeRecord.silent.contains(column) &&
              c.here.row![column] != c.there.row![column] &&
              here[column] == there[column],
        );

  static const _always = {'amount', 'account_id', 'category_id'};

  /// A deleted version's lines aren't shown, so it has no fields.
  Map<String, String> _fields(MergeRecord r) {
    if (r.deleted) return const {};
    final row = r.row!;
    final currency = row['currency'] as String?;
    final legs = r.parts['legs'] ?? const [];
    final names = [
      for (final t in r.parts['entry_tags'] ?? const [])
        if (tags[t['tag_id']] case final tag?) tag.name,
    ]..sort();
    return {
      if (legs.isNotEmpty) ...{
        'amount': [
          for (final l in legs)
            _money(l['amount']! as int, l['currency']! as String),
        ].join(' → '),
        'account_id': [for (final l in legs) ?_account(l['account_id'])]
            .join(' → '),
      },
      // What was really paid, when the Leg is the converted amount (ADR 0025).
      if ((row['original_amount'], row['original_currency'])
          case (final int amount, final String paid))
        'original_amount': _money(amount, paid),
      if (names.isNotEmpty) 'tags': names.join(', '),
      for (final MapEntry(:key, :value) in row.entries)
        if (value != null && value != '')
          if (_text(key, value, currency) case final text?)
            key: _captioned(r.table, key, text),
    };
  }

  /// A Trip has two amounts, so its Trip Budget is named too.
  String? _caption(String table, String column) =>
      table == 'trips' && column == 'amount'
      ? 'tripBudget'
      : _captions[column];

  String _captioned(String table, String column, String value) =>
      switch (_caption(table, column)) {
        final caption? => '${context.tr(caption)}: $value',
        null => value,
      };

  /// [value] of [column] for the user, or null for a column that is only the
  /// app's own.
  String? _text(String column, Object value, String? currency) =>
      switch (column) {
        'title' || 'name' || 'label' || 'description' => '$value',
        'default_currency' || 'display_currency' || 'currency' => '$value',
        'amount' ||
        'daily_amount' ||
        'principal' ||
        'target' ||
        'affordable' ||
        'opening_balance' ||
        'credit_limit' when currency != null => _money(value as int, currency),
        'account_id' || 'parent_id' => _account(value),
        // It is often in another year.
        'target_date' => _day(value as String, year: true),
        'category_id' => switch (categories[value]) {
          final c? => categoryLabel(context, c),
          null => null,
        },
        'paid_date' || 'start_date' || 'end_date' || 'ended_on' || 'first_due' || 'request_date' => _day(value as String),
        'time_zone' => isolate(value as String),
        'local_time' ||
        'statement_day' ||
        'due_day' ||
        'months' ||
        'every' ||
        'last4' => ref.digits('$value'),
        'rate_bp' => ref.digits('${(value as int) / 100}%'),
        'location_based_currency' => context.tr(
          value == 1 ? 'appLockOn' : 'appLockOff',
        ),
        // They can't be said in words: the other card says "changed" too.
        'colour' || 'icon' => context.tr('conflictChanged'),
        'status' => context.tr(
          value == 'pending' ? 'statusPending' : 'statusConfirmed',
        ),
        _ => null,
      };

  String? _account(Object? id) => switch (accounts[id]) {
    final a? => accountPickerName(context, a),
    null => null,
  };

  String get _locale => Localizations.localeOf(context).toString();

  String _money(int minorUnits, String currency) => moneyLine(
    Money(minorUnits, currency),
    _locale,
    arabicIndic: ref.arabicIndic,
    marks: ref.marks,
  );

  String _day(String day, {bool year = false}) {
    final d = CalendarDay.parse(day);
    return formatDay(
      DateTime(d.year, d.month, d.day),
      _locale,
      year: year,
      arabicIndicDigits: ref.arabicIndic,
    );
  }

  String _edited(String hlc) {
    final at = Hlc.timeOf(hlc)!.toLocal();
    final time = (DateFormat.Hm(_locale)..useNativeDigits = false).format(at);
    return context.tr(
      'editedAt',
      args: [
        formatShortDay(at, _locale, arabicIndicDigits: ref.arabicIndic),
        ref.digits(time),
      ],
    );
  }
}
