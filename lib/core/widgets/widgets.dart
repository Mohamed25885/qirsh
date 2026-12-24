import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../digits.dart';
import '../format_money.dart';
import '../number_marks.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'money_text.dart';

// Qirsh's shared widgets, as docs/design/theme.md describes them. Each one is
// checked in Arabic, right-to-left, at text scale 1.3 on a small phone.

/// A small UPPERCASE muted caption above a section: THIS MONTH, CATEGORY.
class SectionCaption extends StatelessWidget {
  const SectionCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    // Arabic has no capitals, and spaced-out letters break its joins: it is
    // set semi-bold instead.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: arabic ? 0 : 1.3,
          fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

/// A Category's round, softly coloured icon: [style] when the user picked a
/// look, else the built-in Category's, else the one of a Category they added
/// (ADR 0018).
class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon(this.category, {this.style, this.radius = 20});

  final String? category;
  final CategoryStyle? style;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? categoryStyles[category] ?? customCategoryStyle;
    return CircleAvatar(
      radius: radius,
      backgroundColor: style.colour.withValues(alpha: 0.18),
      foregroundColor: style.colour,
      child: Icon(style.icon, size: radius),
    );
  }
}

/// One Entry in a list: its Category icon, its name, and the amount in the
/// Default (or Trip) currency, with what was actually paid underneath when
/// that was another currency.
class EntryRow extends StatelessWidget {
  const EntryRow({
    super.key,
    required this.category,
    required this.title,
    required this.amount,
    this.original,
    this.income = false,
    this.note,
    this.subtitle,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
  });

  final EdgeInsetsGeometry padding;

  /// The built-in Category's key, or null for a Category the user added.
  final String? category;

  /// The Category's look when the user changed it; else [category]'s.
  final CategoryStyle? style;
  final String title;
  final Money amount;
  final Money? original;

  /// Income or a Refund: the amount shows with a plus, in green.
  final bool income;

  /// A small caption under the amount, such as "Projected".
  final String? note;

  /// A small muted line under the Title, such as "Food · Birthday": the
  /// Category and Tags. Kept to one line.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final original = this.original;
    final muted = text.bodySmall!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            _CategoryIcon(category, style: style),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // As wide as its amount, up to half of what the icon leaves: past
            // that it shrinks, never wraps. The Title has the rest.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  OneLineMoney(amount, income: income, style: text.bodyLarge),
                  if (original != null && original.currency != amount.currency)
                    OneLineMoney(original, style: muted),
                  if (note != null)
                    Text(note!, textAlign: TextAlign.end, style: muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Heads one day of Entries: the date, and the day's total, muted.
class DayGroupHeader extends StatelessWidget {
  const DayGroupHeader({super.key, required this.label, required this.total});

  /// Today, Yesterday, or the date.
  final String label;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 4),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(child: Text(label, style: style)),
            // Long enough for millions, but never pushing the day out.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.75),
              child: MoneyText(total, style: style),
            ),
          ],
        ),
      ),
    );
  }
}

/// The always-visible line at the bottom of Home and Trip. It is a plain text
/// field, so the keyboard's own microphone dictates into it. Submitting
/// (the keyboard's send key) hands the text to [onSubmit], and the field is
/// cleared only when that returns true. The + opens the full form through
/// [onAdd], and the scan button a receipt's photo through [onScan].
class QuickEntryBar extends StatefulWidget {
  const QuickEntryBar({
    super.key,
    required this.onSubmit,
    required this.onAdd,
    required this.onScan,
    this.currency,
    this.hint,
  });

  /// The currency a line is read in, shown before it (Trip Mode).
  final String? currency;

  /// An example line; Home's when null.
  final String? hint;

  final Future<bool> Function(String text) onSubmit;
  final VoidCallback onAdd;
  final VoidCallback onScan;

  @override
  State<QuickEntryBar> createState() => _QuickEntryBarState();
}

class _QuickEntryBarState extends State<QuickEntryBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit(String text) async {
    if (await widget.onSubmit(text)) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final none = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide.none,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('quickEntryField'),
              controller: _text,
              focusNode: _focus,
              textInputAction: TextInputAction.send,
              // Not onSubmitted: this keeps the focus, so a line that can't be read can
              // be fixed at once.
              onEditingComplete: () => _submit(_text.text),
              decoration: InputDecoration(
                hintText: widget.hint ?? context.tr('quickEntryHint'),
                prefixIconConstraints: const BoxConstraints(),
                prefixIcon: widget.currency == null
                    ? null
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Text(
                              widget.currency!,
                              key: const Key('quickEntryCurrency'),
                              style: Theme.of(context).textTheme.bodySmall!
                                  .copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ),
                      ),
                hintStyle: TextStyle(color: scheme.onSurfaceVariant),
                filled: true,
                fillColor: scheme.surfaceContainer,
                border: none,
                enabledBorder: none,
                focusedBorder: none,
                isDense: true,
                contentPadding: EdgeInsetsDirectional.fromSTEB(
                  widget.currency == null ? 16 : 8,
                  14,
                  6,
                  14,
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const Key('quickEntryScan'),
                      tooltip: context.tr('scan.title'),
                      onPressed: widget.onScan,
                      color: scheme.primary,
                      icon: const Icon(
                        Icons.document_scanner_outlined,
                        size: 20,
                      ),
                    ),
                    // Opens the keyboard, whose own microphone dictates.
                    IconButton(
                      tooltip: context.tr('dictate'),
                      onPressed: _focus.requestFocus,
                      color: scheme.onSurfaceVariant,
                      icon: const Icon(Icons.mic_none, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('quickEntryAdd'),
            tooltip: context.tr('add'),
            onPressed: widget.onAdd,
            style: IconButton.styleFrom(fixedSize: const Size.square(48)),
            iconSize: 24,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

/// The app's main places, in the floating navigation's order.
enum NavTab { home, entries, reports, accounts }

/// The pill-shaped bottom bar that floats over the content.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NavTab selected;
  final ValueChanged<NavTab> onSelected;

  static const _icons = {
    NavTab.home: Icons.home_outlined,
    NavTab.entries: Icons.format_list_bulleted,
    NavTab.reports: Icons.bar_chart,
    NavTab.accounts: Icons.account_balance_wallet_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A flat pill with a hairline border: no shadow, as the design canvas.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: ShapeDecoration(
          color: scheme.surfaceContainer,
          shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        ),
        // The selected fill is one pill that slides between the tabs.
        child: Stack(
          children: [
            Positioned.fill(
              child: SlidingFill(
                index: NavTab.values.indexOf(selected),
                count: NavTab.values.length,
                duration: Motion.medium,
                decoration: ShapeDecoration(
                  color: scheme.secondaryContainer,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            Row(
              children: [
                for (final tab in NavTab.values)
                  Expanded(
                    child: _NavItem(
                      icon: _icons[tab]!,
                      label: context.tr('nav.${tab.name}'),
                      selected: tab == selected,
                      onTap: () => onSelected(tab),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colour = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    // A tooltip as Material's NavigationBar has; it names the item, so the
    // visible label is kept out of semantics and read once.
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 20, color: colour),
                    const SizedBox(height: 2),
                    ExcludeSemantics(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall!.copyWith(
                          fontSize: 11,
                          color: colour,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "3 Pending · Review": a full-width navy card leading to the Inbox.
class InboxBanner extends ConsumerWidget {
  const InboxBanner({
    super.key,
    required this.pending,
    this.paybacks = 0,
    this.reviews = 0,
    this.reading = 0,
    required this.onTap,
  });

  /// All of them, with the [paybacks].
  final int pending;
  final int paybacks;

  /// The Review Items: messages that need a look (ADR 0052).
  final int reviews;

  /// The receipts being read (ADR 0061).
  final int reading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onNavy = dark ? QirshColours.textOnDark : Colors.white;
    final strong = Theme.of(context).textTheme.bodyLarge!
        .copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: onNavy);
    return Material(
      color: QirshColours.navy06,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.inbox_outlined, size: 20, color: onNavy),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  [
                    if (pending > paybacks)
                      context.tr(
                        'pendingCount',
                        args: [ref.digits('${pending - paybacks}')],
                      ),
                    if (paybacks > 0)
                      ref.digits(context.plural('paybackCount', paybacks)),
                    if (reviews > 0)
                      context.tr('reviewCount', args: [ref.digits('$reviews')]),
                    if (reading > 0)
                      ref.digits(context.plural('reading.count', reading)),
                  ].join(' · '),
                  style: strong,
                ),
              ),
              const SizedBox(width: 8),
              // Light blue on dark; on light the navy card keeps white.
              Text(
                context.tr('review'),
                style: strong.copyWith(
                  color: dark ? QirshColours.lightBlue : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An outlined Account chip: its icon, name and, where it helps, balance.
/// Without [onPressed] it only shows the Account. Lay these out in a
/// [ChipRow].
class AccountChip extends StatelessWidget {
  const AccountChip({
    super.key,
    required this.icon,
    required this.name,
    this.balance,
    this.owed = false,
    this.warn = false,
    this.selected = false,
    this.onPressed,
  });

  final IconData icon;
  final String name;
  final Money? balance;

  /// A Credit Card: a balance below zero is what it owes.
  final bool owed;

  /// The balance is below zero and that is a warning: an error-coloured icon.
  final bool warn;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final balance = this.balance;
    final onPressed = this.onPressed;
    final avatar = warn
        ? Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: Theme.of(context).colorScheme.error,
            semanticLabel: context.tr('belowZeroWarning'),
          )
        : Icon(icon, size: 18);
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name),
        // "Cash · EGP 555.00".
        if (balance != null) ...[
          const Text(' · '),
          MoneyText(balance, owed: owed),
        ],
      ],
    );
    // Spaced by the ChipRow it sits in.
    return onPressed == null
        ? Chip(avatar: avatar, label: label)
        : ChoiceChip(
            avatar: avatar,
            label: label,
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onPressed(),
          );
  }
}

/// Rows grouped on one rounded card, with dividers between them: label on
/// the leading side, value on the trailing side.
class InsetGroupedRows extends StatelessWidget {
  const InsetGroupedRows({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Column(
      children: [
        for (final (i, row) in children.indexed) ...[
          if (i > 0) const Divider(height: 1),
          row,
        ],
      ],
    ),
  );
}

/// A Category to pick: its id, its built-in key (null for one the user
/// added) and the name to show.
class CategoryChoice {
  const CategoryChoice({
    required this.id,
    required this.builtIn,
    required this.label,
    this.style,
  });

  final String id;
  final String? builtIn;
  final String label;

  /// The look the user gave it; else the built-in one's, or the custom one.
  final CategoryStyle? style;
}

/// Categories as round icons, 4 to a row, for picking one. With [onAdd] the
/// last cell is New Category.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
    this.onAdd,
  });

  /// In display order.
  final List<CategoryChoice> categories;

  /// The picked Category's id.
  final String? selected;
  final ValueChanged<String> onSelected;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[
      for (final c in categories)
        _CategoryCell(
          c.builtIn,
          c.label,
          style: c.style,
          selected: c.id == selected,
          onTap: () => onSelected(c.id),
        ),
      if (onAdd != null)
        _CategoryCell(
          null,
          context.tr('newCategory'),
          selected: false,
          onTap: onAdd!,
          icon: Icons.add,
        ),
    ];
    return Column(
      children: [
        // Rows rather than a fixed-ratio grid, so cells grow with the text.
        for (var row = 0; row < cells.length; row += 4)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = row; i < row + 4; i++)
                Expanded(child: i < cells.length ? cells[i] : const SizedBox()),
            ],
          ),
      ],
    );
  }
}

class _CategoryCell extends StatelessWidget {
  const _CategoryCell(
    this.category,
    this.label, {
    this.style,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String? category;
  final CategoryStyle? style;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Replaces the Category's own icon (the New Category cell).
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 2,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                ),
              ),
              child: icon != null
                  ? CircleAvatar(
                      radius: 22,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHigh,
                      child: Icon(icon, size: 22),
                    )
                  : _CategoryIcon(category, style: style, radius: 22),
            ),
            const SizedBox(height: 6),
            // Two lines, so "Travel activities" is not cut short.
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// An amount kept on one line, such as "EGP 4,305.00 owed", on the trailing
/// side of a row: it takes up to half the screen's width, and only shrinks
/// when even that is too narrow.
class OneLineMoney extends StatelessWidget {
  const OneLineMoney(
    this.money, {
    super.key,
    this.owed = false,
    this.income = false,
    this.style,
  });

  final Money money;
  final bool owed;
  final bool income;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width / 2),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: MoneyText(money, owed: owed, income: income, style: style),
    ),
  );
}

/// How far a [BottomFade] fades, and so the least bottom padding of the
/// scroll view inside it.
const kBottomFade = 24.0;

/// Fades a scroll view out above a pinned bar (Save, the quick-entry bar),
/// as the design canvas does, instead of cutting it with a hard edge. Give
/// the scroll view at least [kBottomFade] more bottom padding, so its last
/// row scrolls fully clear of the fade.
class BottomFade extends StatelessWidget {
  const BottomFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [Colors.black, Colors.black, Colors.transparent],
      stops: [
        0,
        1 - kBottomFade / rect.height.clamp(kBottomFade, double.infinity),
        1,
      ],
    ).createShader(rect),
    child: child,
  );
}

/// A row of chips that scrolls sideways and never wraps. It reaches the
/// screen's edges past its parent's [inset] (the page padding) and starts its
/// chips at that inset, on the start side in either direction, with a soft
/// fade where chips run under the edge.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children, this.inset = 20});

  final List<Widget> children;

  /// The parent's horizontal padding, which the row bleeds through.
  final double inset;

  @override
  Widget build(BuildContext context) {
    const fade = 16.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth + 2 * inset;
        return OverflowBox(
          minWidth: width,
          maxWidth: width,
          // As tall as the chips, in a list too.
          fit: OverflowBoxFit.deferToChild,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              colors: const [
                Colors.transparent,
                Colors.black,
                Colors.black,
                Colors.transparent,
              ],
              stops: [0, fade / rect.width, 1 - fade / rect.width, 1],
            ).createShader(rect),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
              child: Row(spacing: 8, children: children),
            ),
          ),
        );
      },
    );
  }
}

/// A row of an [InsetGroupedRows]: a label on the leading side and its value
/// on the trailing side at body size; either wraps rather than overflowing.
class ValueRow extends StatelessWidget {
  const ValueRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}

/// An amount's equivalent in the Display Currency, as one muted line:
/// "≈ USD 645", rounded to whole units, in a left-to-right isolate (ADR 0004).
/// A negative amount reads "≈ USD 20 below zero": words, never a minus sign.
class DisplayCurrencyLine extends ConsumerWidget {
  const DisplayCurrencyLine(
    this.amount, {
    super.key,
    required this.currency,
    required this.rate,
    this.style,
  });

  final Money amount;
  final String currency;
  final Rate rate;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final whole = rate.convert(amount, currency).rounded;
    final p = moneyParts(whole, marks: ref.marks, arabicIndic: ref.arabicIndic);
    // "below zero" only if a whole unit is left to be below zero.
    final below = whole.minorUnits < 0 ? ' ${context.tr('belowZero')}' : '';
    final base = style ?? theme.textTheme.bodyMedium!.copyWith(fontSize: 13);
    return Text(
      '≈ $ltrIsolateStart${p.currency} ${p.whole}$ltrIsolateEnd$below',
      style: base.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}
