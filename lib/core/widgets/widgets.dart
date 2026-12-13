import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../digits.dart';
import '../theme.dart';
import 'money_text.dart';

// Qirsh's shared widgets, as docs/design/theme.md describes them. Each one is
// checked in Arabic, right-to-left, at text scale 1.3 on a small phone.

/// A small UPPERCASE muted caption above a section: THIS MONTH, CATEGORY.
class SectionCaption extends StatelessWidget {
  const SectionCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall!.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 1.2,
      ),
    ),
  );
}

/// A Category's round, softly coloured icon. A null [category] is one the
/// user added, which has no built-in look (ADR 0018).
class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon(this.category, {this.radius = 20});

  final String? category;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final style = categoryStyles[category] ?? customCategoryStyle;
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
  });

  /// The built-in Category's key, or null for a Category the user added.
  final String? category;
  final String title;
  final Money amount;
  final Money? original;

  /// Income or a Refund: the amount shows with a plus, in green.
  final bool income;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final original = this.original;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          _CategoryIcon(category),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge,
            ),
          ),
          const SizedBox(width: 12),
          // Flexible, so a long amount wraps instead of overflowing.
          Flexible(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MoneyText(amount, income: income, style: text.bodyLarge),
                if (original != null && original.currency != amount.currency)
                  MoneyText(
                    original,
                    style: text.bodySmall!.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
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
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          MoneyText(total, style: style),
        ],
      ),
    );
  }
}

/// The always-visible line at the bottom of Home and Trip. It is a plain text
/// field, so the keyboard's own microphone dictates into it. Submitting
/// (the keyboard's send key) hands the text to [onSubmit], and the field is
/// cleared only when that returns true. The + opens the full form through
/// [onAdd].
class QuickEntryBar extends StatefulWidget {
  const QuickEntryBar({super.key, required this.onSubmit, required this.onAdd});

  final Future<bool> Function(String text) onSubmit;
  final VoidCallback onAdd;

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
    final none = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide.none,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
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
                hintText: context.tr('quickEntryHint'),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                border: none,
                enabledBorder: none,
                focusedBorder: none,
                contentPadding: const EdgeInsetsDirectional.only(start: 20),
                // Opens the keyboard, whose own microphone dictates.
                suffixIcon: IconButton(
                  tooltip: context.tr('dictate'),
                  onPressed: _focus.requestFocus,
                  icon: const Icon(Icons.mic_none),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: context.tr('logExpense'),
            onPressed: widget.onAdd,
            iconSize: 28,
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
    this.tabs = NavTab.values,
  });

  /// The places that exist so far; the rest arrive with their tickets.
  final List<NavTab> tabs;
  final NavTab selected;
  final ValueChanged<NavTab> onSelected;

  static const _icons = {
    NavTab.home: Icons.home_outlined,
    NavTab.entries: Icons.receipt_long_outlined,
    NavTab.reports: Icons.insights_outlined,
    NavTab.accounts: Icons.account_balance_wallet_outlined,
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(40, 0, 40, 12),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      elevation: 6,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final tab in tabs)
              (tab == selected ? IconButton.filledTonal : IconButton.new)(
                tooltip: context.tr('nav.${tab.name}'),
                onPressed: () => onSelected(tab),
                icon: Icon(_icons[tab]),
              ),
          ],
        ),
      ),
    ),
  );
}

/// "3 Pending · Review": a full-width navy card leading to the Inbox.
class InboxBanner extends ConsumerWidget {
  const InboxBanner({super.key, required this.pending, required this.onTap});

  final int pending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const onNavy = QirshColours.textOnDark;
    return Material(
      color: QirshColours.navy06,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.inbox_outlined, color: onNavy),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  context.tr('pendingCount', args: [ref.digits('$pending')]),
                  style: Theme.of(context).textTheme.titleMedium!
                      .copyWith(color: onNavy),
                ),
              ),
              Text(context.tr('review'), style: const TextStyle(color: onNavy)),
              const Icon(Icons.chevron_right, color: onNavy),
            ],
          ),
        ),
      ),
    );
  }
}

/// An outlined Account chip: its icon, name and, where it helps, balance.
/// Without [onPressed] it only shows the Account. Lay these out in a
/// horizontal scroll.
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
        if (balance != null) ...[
          const SizedBox(width: 8),
          MoneyText(balance, owed: owed),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: onPressed == null
          ? Chip(avatar: avatar, label: label)
          : ChoiceChip(
              avatar: avatar,
              label: label,
              selected: selected,
              showCheckmark: false,
              onSelected: (_) => onPressed(),
            ),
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
  });

  final String id;
  final String? builtIn;
  final String label;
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
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String? category;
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
                  : _CategoryIcon(category, radius: 22),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    ),
  );
}
