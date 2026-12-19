import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/widgets/widgets.dart';
import '../accounts/accounts_providers.dart';

/// "••1234": a Debit Card's last 4 digits, kept left to right in an isolate
/// so Arabic text around it can't reorder it.
String cardTag(String last4, {bool arabicIndic = false}) =>
    '\u2066\u2022\u2022${arabicIndic ? toArabicIndic(last4) : last4}\u2069';

/// [id] if it is a live Debit Card of [accountId], else null.
String? liveCardId(WidgetRef ref, String accountId, String? id) =>
    ref.read(debitCardsFor(accountId)).any((d) => d.id == id) ? id : null;

/// The optional Debit Card of an Expense: a row of chips for the cards of
/// the Bank Account [accountId], with nothing shown when it has none (a Cash
/// Wallet, a Credit Card). Tapping the selected chip clears it.
class DebitCardChips extends ConsumerWidget {
  const DebitCardChips({
    super.key,
    required this.accountId,
    required this.selectedId,
    required this.onChanged,
  });

  final String accountId;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(debitCardsFor(accountId));
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('debitCardOptional')),
        ChipRow(
          inset: 16,
          children: [
            for (final d in cards)
              ChoiceChip(
                key: Key('debitCard.${d.id}'),
                label: Text(
                  '${isolate(d.name)} '
                  '${cardTag(d.last4, arabicIndic: ref.arabicIndic)}',
                ),
                avatar: const Icon(Icons.credit_card, size: 18),
                selected: d.id == selectedId,
                showCheckmark: false,
                onSelected: (_) => onChanged(d.id == selectedId ? null : d.id),
              ),
          ],
        ),
      ],
    );
  }
}
