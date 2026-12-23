import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../domain/account.dart';
import '../../domain/money.dart';
import 'money_text.dart';
import 'qirsh_sheet.dart';

/// The icon that stands for an Account type.
IconData accountIcon(AccountType type) => switch (type) {
  AccountType.cashWallet => Icons.payments_outlined,
  AccountType.bankAccount => Icons.account_balance_outlined,
  AccountType.creditCard => Icons.credit_card_outlined,
  AccountType.goalAccount => Icons.eco_outlined,
};

/// What the Account picker calls [account]: its name, or "Cash" for a Cash
/// Wallet with no title (docs/design/theme.md, ADR 0035).
String accountPickerName(BuildContext context, Account account) =>
    account.name ??
    (account.type == AccountType.cashWallet
        ? context.tr('cash')
        : context.tr('account'));

/// One Account the [AccountSheet] lists.
class AccountSheetEntry {
  const AccountSheetEntry({
    required this.account,
    this.balance,
    this.enabled = true,
    this.note,
  });

  final Account account;

  /// The Account's balance; nothing is shown when null (a pending Cash
  /// Wallet, or External).
  final Money? balance;

  /// False dims the row, never hides it, and tapping it does nothing.
  final bool enabled;

  /// A muted line under the name, such as "Already the From side".
  final String? note;
}

/// Opens the AccountSheet. It returns the picked Account's id, an empty
/// string for External when [includeExternal] is set, or null when the sheet
/// is closed without a pick.
Future<String?> showAccountSheet(
  BuildContext context, {
  required List<AccountSheetEntry> entries,
  String? selectedId,
  bool includeExternal = false,
  bool externalSelected = false,
  String? noneNote,
}) => showQirshSheet<String>(
  context,
  title: context.tr('account'),
  builder: (_) => AccountSheet(
    entries: entries,
    selectedId: selectedId,
    includeExternal: includeExternal,
    externalSelected: externalSelected,
    noneNote: noneNote,
  ),
);

/// The one Account picker (docs/design/theme.md, ADR 0035): a QirshSheet
/// whose rows are grouped in the fixed order Cash Wallets, Bank Accounts,
/// Credit Cards, Goals, with empty groups left out.
class AccountSheet extends StatelessWidget {
  const AccountSheet({
    super.key,
    required this.entries,
    this.selectedId,
    this.includeExternal = false,
    this.externalSelected = false,
    this.noneNote,
  });

  final List<AccountSheetEntry> entries;
  final String? selectedId;
  final bool includeExternal;
  final bool externalSelected;

  /// With a note, the first row is "None" over it, for a pick that can be
  /// left out. It returns an empty id, as External does.
  final String? noneNote;

  static const _groups = [
    (AccountType.cashWallet, 'cashWallets'),
    (AccountType.bankAccount, 'bankAccounts'),
    (AccountType.creditCard, 'creditCards'),
    (AccountType.goalAccount, 'goals'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final children = <Widget>[];
    final none = noneNote;
    if (includeExternal || none != null) {
      children.add(
        _NoAccountRow(
          key: Key(none == null ? 'account.external' : 'account.none'),
          icon: none == null ? Icons.public : Icons.remove,
          title: context.tr(none == null ? 'external' : 'none'),
          note: none ?? context.tr('externalSub'),
          selected: none == null ? externalSelected : selectedId == null,
          onTap: () => Navigator.of(context).pop(''),
        ),
      );
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
        ),
      );
    }
    for (final (type, key) in _groups) {
      final group = [
        for (final e in entries)
          if (e.account.type == type) e,
      ];
      if (group.isEmpty) continue;
      children.add(_SheetCaption(context.tr(key)));
      for (final e in group) {
        children.add(
          _AccountRow(entry: e, selected: e.account.id == selectedId),
        );
      }
    }
    return ListView(
      key: const Key('accountSheet'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: children,
    );
  }
}

/// The muted UPPERCASE group caption inside the sheet.
class _SheetCaption extends StatelessWidget {
  const _SheetCaption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 14, 12, 4),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall!.copyWith(
          fontSize: 11,
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: arabic ? 0 : 1.3,
          fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

/// The External (or None) row: first, above the divider, with no balance.
class _NoAccountRow extends StatelessWidget {
  const _NoAccountRow({
    super.key,
    required this.icon,
    required this.title,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                _IconTile(icon: icon),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        note,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check, size: 20, color: scheme.primary)
                else
                  const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of the sheet: an Account, its balance and a check when picked.
class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.entry, required this.selected});

  final AccountSheetEntry entry;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final account = entry.account;
    final balance = entry.balance;
    final row = Material(
      color: selected ? scheme.secondaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('account.${account.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: entry.enabled
            ? () => Navigator.of(context).pop(account.id)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              _IconTile(icon: accountIcon(account.type)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      accountPickerName(context, account),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (entry.note != null)
                      Text(
                        entry.note!,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (balance != null)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: MoneyText(
                      balance,
                      owed: account.type.owesBelowZero,
                      style: theme.textTheme.bodyMedium!.copyWith(fontSize: 14),
                    ),
                  ),
                ),
              if (selected)
                Icon(Icons.check, size: 20, color: scheme.primary)
              else
                const SizedBox(width: 20),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: entry.enabled,
      selected: selected,
      child: Opacity(opacity: entry.enabled ? 1 : 0.4, child: row),
    );
  }
}

/// The 36 rounded tile that holds an Account's icon.
class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: scheme.primary),
    );
  }
}
