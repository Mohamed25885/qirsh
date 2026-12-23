import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import 'captioned_field.dart';
import 'money_text.dart';

/// The Account field on a form (docs/design/theme.md, ADR 0035): an
/// UPPERCASE caption above a 52-high outlined (radius 12) row with the
/// Account's icon, its name, its balance muted at the end and a chevron that
/// mirrors in Arabic. Tapping it opens the AccountSheet.
///
/// The External variant passes [detail] ("Outside your Accounts") and no
/// [balance].
class AccountFieldRow extends StatelessWidget {
  const AccountFieldRow({
    super.key,
    required this.caption,
    required this.icon,
    required this.name,
    this.balance,
    this.owed = false,
    this.warn = false,
    this.detail,
    required this.onTap,
  });

  final String caption;
  final IconData icon;
  final String name;
  final Money? balance;

  /// A Credit Card: its balance below zero reads "owed".
  final bool owed;

  /// The balance is below zero and that is a warning: an amber icon takes the
  /// place of the Account icon.
  final bool warn;

  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final balance = this.balance;
    final detail = this.detail;
    return CaptionedField(
      caption: caption,
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outline),
              ),
              child: Row(
                spacing: 10,
                children: [
                  warn
                      ? Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: scheme.error,
                          semanticLabel: context.tr('belowZeroWarning'),
                        )
                      : Icon(icon, size: 20, color: scheme.primary),
                  Expanded(
                    flex: 2,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (balance != null)
                    Expanded(
                      flex: 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: MoneyText(
                          balance,
                          owed: owed,
                          style: muted,
                        ),
                      ),
                    )
                  else if (detail != null)
                    Expanded(
                      flex: 3,
                      child: Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: muted,
                      ),
                    ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
