import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../data/database.dart' show Category;
import '../../data/providers.dart';
import '../../data/saved_answers_repository.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';
import '../../domain/receipt_rules.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'split_text.dart';

/// The shop [split] is from, to know its receipts by; empty while it only has
/// a Title that Qirsh gave it.
String shopOf(BuildContext context, WidgetRef ref, BillSplit split) {
  final given = [
    context.tr('kind.expense'),
    for (final c in ref.read(categoriesProvider).value ?? <Category>[])
      categoryLabel(context, c),
  ];
  return given.contains(split.title) ? '' : split.title;
}

/// Asks about the lines of a receipt whose numbers can't be told apart
/// (ADR 0065).
class UnclearLinesCard extends ConsumerWidget {
  const UnclearLinesCard(this.split, this.onChanged, {super.key});

  final BillSplit split;
  final ValueChanged<BillSplit> onChanged;

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    final answers = ref.read(savedAnswersRepositoryProvider);
    final shop = shopOf(context, ref, split);
    final shape = ReceiptLine.of(
      split.unclear.first.line!,
      Money.decimalsOf(split.currency),
    ).shape;
    final last = (await answers.layoutsOf(shop))
        .where((l) => l.shape == shape && l.matches > 0)
        .firstOrNull;
    if (!context.mounted) return;
    final answered = await showQirshSheet<(BillSplit, LineAnswer?)>(
      context,
      builder: (_) => _LineQuestion(split, last?.answer),
    );
    if (answered == null || !context.mounted) return;
    onChanged(answered.$1);
    if (answered.$2 case final answer?) {
      await saveOrShowError(
        context,
        () => answers.rememberLayout(shop, answer),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const Key('unclearLines'),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.primary),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Icon(Icons.help_outline, color: scheme.primary),
                Expanded(
                  child: Text(
                    ref.digits(
                      context.plural(
                        'receiptLines.count',
                        split.unclear.length,
                      ),
                    ),
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('receiptLines.note'),
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            PillButton(
              key: const Key('sortLines'),
              label: context.tr('receiptLines.sort'),
              onPressed: () => _ask(context, ref),
            ),
            PillButton(
              key: const Key('skipLines'),
              kind: PillKind.ghost,
              label: context.tr('receiptLines.skip'),
              onPressed: () => onChanged(split.skipUnclear()),
            ),
          ],
        ),
      ),
    );
  }
}

/// An amber line that asks the user to look at a price.
class CheckNote extends StatelessWidget {
  const CheckNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = theme.colorScheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Icon(Icons.warning_amber_rounded, size: 18, color: colour),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: colour,
            ),
          ),
        ),
      ],
    );
  }
}

/// Which number of the first unclear line is the total, then which is the
/// quantity, then what that makes of every line printed the same way. Closes
/// with the bill to use and the answer to remember, or null when it is left
/// alone.
class _LineQuestion extends ConsumerStatefulWidget {
  const _LineQuestion(this.split, this.last);

  final BillSplit split;

  /// The answer for this shop before: it starts with what that makes.
  final LineAnswer? last;

  @override
  ConsumerState<_LineQuestion> createState() => _LineQuestionState();
}

class _LineQuestionState extends ConsumerState<_LineQuestion> {
  late final _line = widget.split.unclear.first.line!;
  late final _read = ReceiptLine.of(
    _line,
    Money.decimalsOf(widget.split.currency),
  );
  late int? _total = widget.last?.total;
  late LineAnswer? _answer = widget.last;

  void _quantityIs(int? index) => setState(
    () => _answer = LineAnswer(
      shape: _read.shape,
      total: _total!,
      quantity: index,
    ),
  );

  void _startOver() => setState(() {
    _total = null;
    _answer = null;
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _answer == null ? _question(context) : _result(context),
    ),
  );

  Text _title(BuildContext context, String text) => Text(
    text,
    style: Theme.of(context).textTheme.titleLarge!
        .copyWith(fontSize: 20, fontWeight: FontWeight.w600),
  );

  TextStyle _muted(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyMedium!
      .copyWith(
        fontSize: 13,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  List<Widget> _question(BuildContext context) {
    final theme = Theme.of(context);
    final muted = _muted(context);
    final total = _total;
    // With two numbers the other one is known: only what it is, is not.
    final other = total != null && _read.numbers.length == 2 ? 1 - total : null;
    return [
      Text(
        ref.digits(
          context.tr(
            'receiptLines.step',
            args: [if (total == null) '1' else '2', '2'],
          ),
        ),
        style: muted,
      ),
      _title(
        context,
        other != null
            ? context.tr(
                'receiptLines.whatIs',
                args: [isolate(ref.digits(_read.numbers[other]))],
              )
            : context.tr(
                total == null
                    ? 'receiptLines.whichTotal'
                    : 'receiptLines.whichQuantity',
              ),
      ),
      const SizedBox(height: 12),
      Text(context.tr('receiptLines.asRead'), style: muted),
      const SizedBox(height: 4),
      Container(
        key: const Key('lineRead'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(isolate(_line), style: theme.textTheme.bodyLarge),
      ),
      const SizedBox(height: 16),
      if (other == null)
        Row(
          // As the line itself runs, whatever the phone's language.
          textDirection: Bidi.startsWithRtl(_line)
              ? TextDirection.rtl
              : TextDirection.ltr,
          spacing: 10,
          children: [
            for (final (i, number) in _read.numbers.indexed)
              Expanded(
                child: OutlinedButton(
                  key: Key('lineNumber.$i'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 72),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: i == total
                      ? null
                      : total == null
                      ? () => setState(() => _total = i)
                      : () => _quantityIs(i),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          ref.digits(number),
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontSize: 22),
                        ),
                        if (i == total)
                          Text(
                            context.tr('receiptLines.total'),
                            style: const TextStyle(fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        )
      else ...[
        PillButton(
          key: const Key('otherIsQuantity'),
          kind: PillKind.outlined,
          label: context.tr('receiptLines.quantity'),
          onPressed: () => _quantityIs(other),
        ),
        const SizedBox(height: 10),
        PillButton(
          key: const Key('otherIsPrice'),
          kind: PillKind.outlined,
          label: context.tr('receiptLines.priceOfOne'),
          onPressed: () => _quantityIs(null),
        ),
      ],
      const SizedBox(height: 16),
      if (total == null)
        PillButton(
          key: const Key('skipQuestion'),
          kind: PillKind.ghost,
          label: context.tr('receiptLines.skip'),
          onPressed: () =>
              Navigator.of(context).pop((widget.split.skipUnclear(), null)),
        )
      else
        PillButton(
          key: const Key('backToTotal'),
          kind: PillKind.ghost,
          label: context.tr('receiptLines.back'),
          onPressed: _startOver,
        ),
    ];
  }

  List<Widget> _result(BuildContext context) {
    final theme = Theme.of(context);
    final split = widget.split;
    final answer = _answer!;
    final say = SplitText(context, ref);
    final dishes = [
      for (final d in split.unclear)
        if (answeredDish(split, d, answer) case final dish
            when dish.line == null)
          dish,
    ];
    return [
      _title(context, context.tr('receiptLines.isRight')),
      Text(context.tr('receiptLines.sameWay'), style: _muted(context)),
      const SizedBox(height: 12),
      for (final (i, dish) in dishes.indexed)
        Card(
          key: Key('lineResult.$i'),
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        say.dish(dish),
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      say.money(dish.price, split.currency),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
                if (dish.check)
                  CheckNote(
                    context.tr('receiptLines.misfit'),
                    key: Key('lineMisfit.$i'),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 8),
      PillButton(
        key: const Key('useAnswer'),
        label: context.tr('receiptLines.use'),
        onPressed: () => Navigator.of(context).pop((
          withAnswer(
            split,
            answer,
            rest: context.tr('splitRest'),
            layout: SavedAnswersRepository.layoutId(
              shopOf(context, ref, split),
              answer.shape,
            ),
          ),
          // One that fits no line teaches nothing.
          dishes.every((d) => d.check) ? null : answer,
        )),
      ),
      PillButton(
        key: const Key('changeAnswer'),
        kind: PillKind.ghost,
        label: context.tr('receiptLines.change'),
        onPressed: _startOver,
      ),
    ];
  }
}
