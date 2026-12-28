import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contact_picker.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart' show isolate;
import '../../core/languages.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/share_text.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/snackbars.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';
import '../budgets/budgets_providers.dart';
import '../entries/entries_providers.dart';
import '../entries/foreign_spend.dart';
import 'split_dishes.dart';
import 'split_extras.dart';
import 'split_message.dart';
import 'split_text.dart';
import 'split_who_paid.dart';
import 'unclear_lines.dart';

/// Everyone the user split a bill with, the last ones first.
final peopleProvider = StreamProvider<List<SplitPerson>>(
  (ref) => ref.watch(peopleRepositoryProvider).watchAll(),
);

/// Starts a Bill Split, or asks about the unfinished one first. It closes the
/// sheet it is called from; a form that starts one with [from] stays under it.
/// Returns whether [from] was saved, so that form is done too; null when it
/// was never opened.
Future<bool?> openSplit(
  BuildContext context,
  WidgetRef ref, {
  BillSplit? from,
}) async {
  final nav = Navigator.of(context);
  final drafts = ref.read(billDraftRepositoryProvider);
  final fresh =
      from ??
      BillSplit.start(
        currency: ref.read(settingsProvider).value?.defaultCurrency ?? 'EGP',
        day: ref.read(currentMonthDayProvider),
      );
  if (from == null) nav.pop();
  final draft = await drafts.read();
  if (!nav.mounted) return null;
  var split = fresh;
  if (draft != null && draft.toJson() != from?.toJson()) {
    final goOn = await showQirshSheet<bool>(
      nav.context,
      builder: (_) => _UnfinishedSplit(draft),
    );
    if (goOn == null || !nav.mounted) return null;
    if (goOn) {
      split = draft;
    } else {
      await drafts.discard();
      if (!nav.mounted) return null;
    }
  }
  final saved = await nav.push(
    MotionPageRoute<bool>(builder: (_) => SplitScreen(split)),
  );
  final own =
      identical(split, from) ||
      from?.source != null && split.source == from!.source;
  return own ? saved ?? false : null;
}

/// [openSplit] for a form. Its own unfinished split goes on, unless the form
/// has changed since: [before] is what it was opened with then.
Future<bool?> openFormSplit(
  BuildContext context,
  WidgetRef ref,
  BillSplit from, {
  required String? before,
}) async {
  final drafts = ref.read(billDraftRepositoryProvider);
  final answers = ref.read(savedAnswersRepositoryProvider);
  final shop = shopOf(context, ref, from), rest = context.tr('splitRest');
  BillSplit? open;
  if (before == from.toJson()) {
    open = await drafts.read();
  } else if (before != null) {
    await drafts.discard();
  }
  open ??= await answers.settled(from, shop, rest);
  return context.mounted ? openSplit(context, ref, from: open) : null;
}

class _UnfinishedSplit extends ConsumerWidget {
  const _UnfinishedSplit(this.draft);

  final BillSplit draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Icon(
                  Icons.group_outlined,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('unfinishedSplit'),
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        if (draft.title.isNotEmpty) draft.title,
                        ref.digits(
                          context.plural('peopleCount', draft.everyone.length),
                        ),
                        context.tr(
                          'splitStoppedAt',
                          args: [SplitText(context, ref).step(draft.step)],
                        ),
                      ].join(' · '),
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PillButton(
            key: const Key('continueSplit'),
            label: context.tr('continueSplit'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          PillButton(
            key: const Key('splitStartOver'),
            kind: PillKind.ghost,
            label: context.tr('startOver'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

/// Splits a bill step by step (ADR 0034). It works on any [BillSplit], typed
/// or read from a receipt, and keeps every change as the draft. It pops true
/// once it has saved something.
class SplitScreen extends ConsumerStatefulWidget {
  const SplitScreen(this.split, {super.key});

  final BillSplit split;

  @override
  ConsumerState<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends ConsumerState<SplitScreen> {
  /// One left at the last step opens on who paid, if it saves anything: an
  /// Account picked then may be gone.
  late BillSplit _split =
      widget.split.saves && widget.split.step == SplitStep.share
      ? widget.split.copyWith(step: SplitStep.whoPaid)
      : widget.split;

  /// The rates typed on the who-paid step.
  final _foreign = ForeignSpend();

  /// The extras whose text isn't a number.
  final _invalid = <String>{};
  bool _finishing = false;

  /// The message's language; null for the app's.
  String? _language;

  /// A name typed on the People step and not added yet.
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _foreign.dispose();
    super.dispose();
  }

  void _set(BillSplit split) {
    setState(() => _split = split);
    final drafts = ref.read(billDraftRepositoryProvider);
    unawaited(
      saveOrShowError(
        context,
        () => split.isEmpty ? drafts.discard() : drafts.save(split),
      ),
    );
  }

  /// The Accounts to pay with. A first Cash Wallet picked on Add Expense is one
  /// too: it is created when the bill is saved.
  List<AccountBalance> _accounts(AsyncValue<List<AccountBalance>> ledger) {
    final all = ledger.value ?? const <AccountBalance>[];
    final currency = _split.currency;
    final id = _split.account;
    return id != AccountsRepository.cashWalletId(currency) ||
            all.any((b) => b.account.id == id)
        ? all
        : [
            ...all,
            (
              account: AccountsRepository.newCashWallet(currency),
              balance: Money(0, currency),
            ),
          ];
  }

  void _goTo(SplitStep step) {
    FocusManager.instance.primaryFocus?.unfocus();
    // The fields open again with what the bill has.
    _invalid.clear();
    final split = _split.step == SplitStep.whoPaid
        ? withAccounts(_split, _accounts(ref.read(balancesProvider)))
        : _split;
    // Past the dishes, what comes on top builds on their prices.
    final next = split.copyWith(step: step);
    _set(step.index > SplitStep.dishes.index ? next.skipUnclear() : next);
  }

  void _next(SplitStep next) async {
    // A name nobody pressed + for is in the bill too.
    if (_name.text.trim().isNotEmpty) {
      if (!await _addNamed(_name.text)) return;
      _name.clear();
    }
    _goTo(next);
  }

  void _add(SplitPerson person) {
    if (_split.people.any((p) => p.id == person.id)) return;
    _set(_split.copyWith(people: [..._split.people, person]));
  }

  /// False when it couldn't be, and the user was told, or this has closed.
  Future<bool> _addNamed(String name) async {
    SplitPerson? person;
    await saveOrShowError(context, () async {
      person = await ref.read(peopleRepositoryProvider).named(name);
    });
    if (person == null || !mounted) return false;
    _add(person!);
    return true;
  }

  void _deleteDish(int index) {
    final dish = _split.dishes[index];
    _set(_split.copyWith(dishes: [..._split.dishes]..removeAt(index)));
    showUndoSnackbar(
      ScaffoldMessenger.of(context),
      message: context.tr('dishDeleted'),
      undoLabel: context.tr('undo'),
      onUndo: () {
        if (!mounted) return;
        // Into the bill as it is by then, without anyone who has left it.
        final there = _split.everyone;
        final back = dish.eaters.every(there.contains)
            ? dish
            : dish.copyWith(
                eaters: [...dish.eaters.where(there.contains)],
                percents: () => null,
              );
        final dishes = [..._split.dishes];
        dishes.insert(index.clamp(0, dishes.length), back);
        _set(_split.copyWith(dishes: dishes));
      },
    );
  }

  /// Whether every step before [step] has what it needs.
  ///
  /// What is saved is reached only from who paid, when that is [ready]: its
  /// Accounts can be gone, and its rates depend on the day.
  bool _canOpen(SplitStep step, {required bool ready}) =>
      _invalid.isEmpty &&
      SplitStep.values.take(step.index).every(_split.isDone) &&
      (step != SplitStep.share ||
          !_split.saves ||
          _split.step == SplitStep.share ||
          _split.step == SplitStep.whoPaid && ready);

  /// Back to who paid from the last step, for the rates of another day or
  /// currency.
  SplitStep get _stepForRates => _split.saves && _split.step == SplitStep.share
      ? SplitStep.whoPaid
      : _split.step;

  Future<void> _finish() async {
    setState(() => _finishing = true);
    final split = _split;
    final title = split.title.isEmpty ? context.tr('sharedBill') : split.title;
    final entries = ref.read(entriesRepositoryProvider);
    final rates = {
      for (final key in splitRates(
        split,
        _accounts(ref.read(balancesProvider)),
        ref.read(settingsProvider).value?.defaultCurrency ?? split.currency,
      ))
        (key.from, key.to): ?_foreign.typed(key),
    };
    final done = await saveOrShowError(context, () async {
      if (split.saves) {
        await entries.logBill(split, title: title, rates: rates);
        return;
      }
      await ref.read(peopleRepositoryProvider).splitWith([
        for (final p in _split.people) p.id,
      ]);
      await ref.read(billDraftRepositoryProvider).discard();
    });
    if (!mounted) return;
    if (done) {
      Navigator.of(context).pop(split.saves);
    } else {
      setState(() => _finishing = false);
    }
  }

  /// Opens the phone's share sheet from [button].
  Future<void> _share(BuildContext button, String text) async {
    final box = button.findRenderObject()! as RenderBox;
    try {
      await ref.read(shareTextProvider)(
        text,
        from: box.localToGlobal(Offset.zero) & box.size,
      );
    } on Exception catch (e) {
      debugPrint('Not shared: $e');
      if (!mounted) return;
      showInfoSnackbar(
        ScaffoldMessenger.of(context),
        context.tr('shareFailed'),
      );
    }
  }

  Future<void> _rename() async {
    final title = await showInputDialog<String>(
      context,
      title: context.tr('splitPlace'),
      initialText: _split.title,
      fieldKey: const Key('splitPlaceField'),
      confirmKey: const Key('splitPlaceSave'),
      parse: (text) => text.trim(),
      invalidText: '',
    );
    if (title != null && mounted) _set(_split.copyWith(title: title));
  }

  Future<void> _pickDay() async {
    final day = await pickDay(context, _split.day);
    if (day != null && mounted) {
      _set(_split.copyWith(day: day, step: _stepForRates));
    }
  }

  Future<void> _pickCurrency() async {
    final currency = await showCurrencySheet(
      context,
      selected: _split.currency,
    );
    if (currency == null || currency.isEmpty || !mounted) return;
    final split = _split.inCurrency(currency);
    _invalid.clear();
    // Less tax can leave a deposit too big: back to where that is said.
    _set(
      split.copyWith(
        step:
            SplitStep.values
                .take(split.step.index)
                .where((s) => !split.isDone(s))
                .firstOrNull ??
            _stepForRates,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final say = SplitText(context, ref);
    final step = _split.step;
    final accounts = _accounts(ref.watch(balancesProvider));
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final split = step == SplitStep.whoPaid
        ? withAccounts(_split, accounts)
        : _split;
    final rates = step == SplitStep.whoPaid && home != null
        ? splitRates(split, accounts, home)
        : const <DayRateKey>[];
    final ready =
        split.isDone(step) &&
        (step != SplitStep.extras || _invalid.isEmpty) &&
        rates.every((key) => _foreign.watchRate(ref, key) != null);
    final shares = split.shares;
    final language = _language ?? context.locale.languageCode;
    final words = step == SplitStep.share
        ? ref.watch(messageWordsProvider(language)).value
        : null;
    final marks = ref.marks;
    final arabicIndic = ref.arabicIndic;
    String? message([String? only]) => words == null
        ? null
        : splitMessage(
            split,
            words,
            language: language,
            marks: marks,
            arabicIndic: arabicIndic,
            only: only,
          );
    final next = SplitStep.values.elementAtOrNull(step.index + 1);
    final sum = switch (step) {
      SplitStep.people || SplitStep.dishes => shares.dishes,
      SplitStep.whoPaid when split.saves => shares.of[splitMe]!,
      _ => shares.total,
    };
    return PopScope(
      canPop: step.index == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _goTo(SplitStep.values[step.index - 1]);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('closeSplit'),
            tooltip: context.tr('close'),
            icon: const Icon(Icons.close),
            // Not maybePop: that is the back gesture, which goes a step back.
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('splitBill'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (_split.title.isNotEmpty)
                Text(
                  _split.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          actions: [
            PopupMenuButton<VoidCallback>(
              key: const Key('splitMenu'),
              tooltip: context.tr('splitMenu'),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('splitPlace'),
                  value: _rename,
                  child: Text(context.tr('splitPlace')),
                ),
                PopupMenuItem(
                  key: const Key('splitDay'),
                  value: _pickDay,
                  child: Text(context.tr('splitDay')),
                ),
                PopupMenuItem(
                  key: const Key('splitCurrency'),
                  value: _pickCurrency,
                  child: Text(
                    '${context.tr('currency')} · ${isolate(_split.currency)}',
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: SplitStepper(
                current: step,
                onOpen: _goTo,
                canOpen: (step) => _canOpen(step, ready: ready),
              ),
            ),
            Expanded(
              child: BottomFade(
                child: SingleChildScrollView(
                  key: ValueKey(step),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: switch (step) {
                    SplitStep.people => _PeopleStep(
                      _split,
                      _set,
                      name: _name,
                      onAdd: _add,
                      onAddNamed: _addNamed,
                    ),
                    SplitStep.dishes => SplitDishesStep(
                      _split,
                      _set,
                      onDelete: _deleteDish,
                    ),
                    SplitStep.extras => SplitExtrasStep(
                      _split,
                      _set,
                      onInvalid: (field, invalid) => setState(
                        () => invalid
                            ? _invalid.add(field)
                            : _invalid.remove(field),
                      ),
                    ),
                    SplitStep.whoPaid when split.saves => SplitWhoPaidStep(
                      split,
                      _set,
                      accounts: accounts,
                      rates: rates,
                      foreign: _foreign,
                      onRate: () => setState(() {}),
                    ),
                    SplitStep.whoPaid => _NotInBill(split),
                    SplitStep.share => _ShareStep(
                      split,
                      message: message() ?? '',
                      language: language,
                      onLanguage: (picked) =>
                          setState(() => _language = picked),
                      onShare: words == null
                          ? null
                          : (button, id) => _share(button, message(id)!),
                    ),
                  },
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  children: [
                    if (step != SplitStep.share && sum.minorUnits > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.tr(
                                  step == SplitStep.whoPaid && split.saves
                                      ? 'yourShare'
                                      : 'splitSum_${step.name}',
                                ),
                                style: theme.textTheme.bodyMedium!.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Text(
                              say.money(sum.minorUnits, sum.currency),
                              key: const Key('splitSum'),
                              style: theme.textTheme.bodyLarge!.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // The button of the next step is in the same place: a
                    // double tap must not press that one too.
                    TweenAnimationBuilder(
                      key: ValueKey(step),
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 400),
                      builder: (_, opened, button) =>
                          AbsorbPointer(absorbing: opened < 1, child: button),
                      child: next != null
                          ? PillButton(
                              key: const Key('splitNext'),
                              label: context.tr(
                                'splitNext',
                                args: [say.step(next)],
                              ),
                              onPressed: ready ? () => _next(next) : null,
                            )
                          : Row(
                              spacing: 10,
                              children: [
                                Expanded(
                                  child: PillButton(
                                    key: const Key('splitNext'),
                                    kind: PillKind.outlined,
                                    label: context.tr(
                                      split.saves ? 'save' : 'done',
                                    ),
                                    onPressed: _finishing ? null : _finish,
                                  ),
                                ),
                                Expanded(
                                  child: Builder(
                                    builder: (button) => PillButton(
                                      key: const Key('shareBill'),
                                      icon: Icons.ios_share,
                                      label: context.tr('shareTheBill'),
                                      onPressed: words == null
                                          ? null
                                          : () => _share(button, message()!),
                                    ),
                                  ),
                                ),
                              ],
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

/// The steps of a Bill Split as bars with their names; a tap opens one that
/// can be opened.
class SplitStepper extends ConsumerWidget {
  const SplitStepper({
    super.key,
    required this.current,
    required this.onOpen,
    required this.canOpen,
  });

  final SplitStep current;
  final ValueChanged<SplitStep> onOpen;
  final bool Function(SplitStep) canOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final say = SplitText(context, ref);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        for (final step in SplitStep.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: step == current,
              enabled: canOpen(step),
              child: InkWell(
                key: Key('splitStep.${step.name}'),
                onTap: step != current && canOpen(step)
                    ? () => onOpen(step)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: step.index <= current.index
                              ? scheme.primary
                              : scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Text(
                        say.step(step),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: step == current
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                          fontWeight: step == current ? FontWeight.w600 : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PeopleStep extends ConsumerStatefulWidget {
  const _PeopleStep(
    this.split,
    this.onChanged, {
    required this.name,
    required this.onAdd,
    required this.onAddNamed,
  });

  final BillSplit split;
  final ValueChanged<BillSplit> onChanged;
  final TextEditingController name;
  final ValueChanged<SplitPerson> onAdd;
  final Future<bool> Function(String) onAddNamed;

  @override
  ConsumerState<_PeopleStep> createState() => _PeopleStepState();
}

class _PeopleStepState extends ConsumerState<_PeopleStep> {
  TextEditingController get _name => widget.name;
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _addTyped() async {
    final name = _name.text;
    if (name.trim().isEmpty) return;
    _name.clear();
    await widget.onAddNamed(name);
    if (mounted) _focus.requestFocus();
  }

  Future<void> _pickContact() async {
    final name = await ref.read(contactPickerProvider)();
    if (name == null || name.trim().isEmpty || !mounted) return;
    await widget.onAddNamed(name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final split = widget.split;
    final you = context.tr('you');
    final recent = [
      for (final p in ref.watch(peopleProvider).value ?? <SplitPerson>[])
        if (!split.people.any((q) => q.id == p.id)) p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsetGroupedRows(
          children: [
            ToggleRow(
              key: const Key('splitMe'),
              title: context.tr('includeMyself'),
              subtitle: context.tr('includeMyselfNote'),
              value: split.includeMe,
              onChanged: (on) => widget.onChanged(
                on ? split.copyWith(includeMe: true) : split.without(splitMe),
              ),
            ),
          ],
        ),
        SectionCaption(
          ref.digits(
            context.tr('inThisBill', args: ['${split.everyone.length}']),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (split.includeMe)
              PersonChip(id: splitMe, name: you, selected: true),
            for (final p in split.people)
              PersonChip(
                key: Key('inBill.${p.id}'),
                id: p.id,
                name: p.name,
                selected: true,
                onRemove: () => widget.onChanged(split.without(p.id)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Expanded(
              child: TextField(
                key: const Key('addName'),
                controller: _name,
                focusNode: _focus,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: context.tr('addName'),
                  suffixIcon: ValueListenableBuilder(
                    valueListenable: _name,
                    builder: (context, text, _) => IconButton(
                      key: const Key('addNameButton'),
                      tooltip: context.tr('addName'),
                      icon: const Icon(Icons.add),
                      onPressed: text.text.trim().isEmpty ? null : _addTyped,
                    ),
                  ),
                ),
                onSubmitted: (_) => _addTyped(),
              ),
            ),
            IconButton.outlined(
              key: const Key('pickContact'),
              tooltip: context.tr('pickContact'),
              style: IconButton.styleFrom(
                fixedSize: const Size.square(56),
                side: BorderSide(color: theme.colorScheme.outline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.contacts_outlined),
              onPressed: _pickContact,
            ),
          ],
        ),
        if (recent.isNotEmpty) ...[
          SectionCaption(context.tr('recentPeople')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in recent.take(12))
                PersonChip(
                  key: Key('recent.${p.id}'),
                  id: p.id,
                  name: p.name,
                  onTap: () => widget.onAdd(p),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Text(context.tr('peopleNote'), style: muted),
      ],
    );
  }
}

/// Who paid, when the user isn't in the bill: nothing to say.
class _NotInBill extends StatelessWidget {
  const _NotInBill(this.split);

  final BillSplit split;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          context.tr('notInBill'),
          style: theme.textTheme.titleMedium!.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('notInBillNote'),
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _ShareRows(split),
      ],
    );
  }
}

class _ShareStep extends ConsumerWidget {
  const _ShareStep(
    this.split, {
    required this.message,
    required this.language,
    required this.onLanguage,
    required this.onShare,
  });

  final BillSplit split;
  final String message;
  final String language;
  final ValueChanged<String> onLanguage;
  final void Function(BuildContext button, String id)? onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final strong = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
    );
    final say = SplitText(context, ref);
    final shares = split.shares;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShareRows(split, onShare: onShare),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    shares.left == shares.total
                        ? 'addsUpToBill'
                        : 'addsUpAfterDeposit',
                  ),
                  style: muted,
                ),
              ),
              Text(
                say.money(shares.left.minorUnits, split.currency),
                key: const Key('splitTotal'),
                style: strong,
              ),
              Icon(Icons.check, size: 18, color: theme.colorScheme.primary),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          [
            if (!split.saves)
              context.tr('splitNothingSaved')
            else ...[
              context.tr(
                split.shares.toPay(splitMe).minorUnits > 0
                    ? 'splitSavesShare'
                    : 'splitSavesNoShare',
              ),
              if (split.owing.isNotEmpty) context.tr('splitOthersOwe'),
            ],
          ].join(' '),
          style: muted,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: SectionCaption(context.tr('messagePreview'))),
            PillButton(
              key: const Key('messageLanguage'),
              kind: PillKind.outlined,
              compact: true,
              icon: Icons.translate,
              label: supportedLanguages[language]!.name,
              onPressed: () async {
                final picked = await showPickerSheet<String>(
                  context,
                  title: context.tr('messageLanguage'),
                  selected: language,
                  options: [
                    for (final MapEntry(key: code, :value)
                        in supportedLanguages.entries)
                      (value: code, label: value.name, leading: null),
                  ],
                );
                if (picked != null) onLanguage(picked.value);
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            message,
            key: const Key('messagePreview'),
            textDirection: language == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr,
            textAlign: TextAlign.start,
            style: theme.textTheme.bodyMedium!.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// What each one pays, or gets back; with [onShare], each with a share button.
class _ShareRows extends ConsumerWidget {
  const _ShareRows(this.split, {this.onShare});

  final BillSplit split;
  final void Function(BuildContext button, String id)? onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final strong = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
    );
    final say = SplitText(context, ref);
    final shares = split.shares;
    return InsetGroupedRows(
      children: [
        for (final id in split.everyone)
          Padding(
            key: Key('share.$id'),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
            child: Row(
              spacing: 8,
              children: [
                PersonAvatar(id: id, name: say.name(split, id)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        say.name(split, id),
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (id == split.depositBy && split.deposit > 0)
                        Text(
                          context.tr(
                            'paidDeposit',
                            args: [say.money(split.deposit, split.currency)],
                          ),
                          style: muted,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    shares.toPay(id).minorUnits < 0
                        ? context.tr(
                            'getsBack',
                            args: [
                              say.money(
                                -shares.toPay(id).minorUnits,
                                split.currency,
                              ),
                            ],
                          )
                        : say.money(
                            shares.toPay(id).minorUnits,
                            split.currency,
                          ),
                    textAlign: TextAlign.end,
                    style: strong,
                  ),
                ),
                if (onShare case final share?)
                  Builder(
                    builder: (button) => IconButton(
                      key: Key('shareOne.$id'),
                      tooltip: context.tr(
                        'shareOneShare',
                        args: [say.name(split, id)],
                      ),
                      color: theme.colorScheme.primary,
                      icon: const Icon(Icons.ios_share),
                      onPressed: () => share(button, id),
                    ),
                  )
                else
                  const SizedBox(width: 4, height: 48),
              ],
            ),
          ),
      ],
    );
  }
}
