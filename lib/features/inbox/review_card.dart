import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../data/review_items_repository.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/message_reader.dart';
import '../../domain/money.dart';
import '../entries/add_entry_screen.dart';
import '../entries/entries_providers.dart';
import '../entries/entry_undo.dart';
import 'inbox_providers.dart';
import 'message_kind_name.dart';

/// One Review Item (ADR 0052): what its message said for certain, why it needs
/// the user, and what to do. A reversal shows the payment it seems to cancel;
/// any other opens the Add form, filled in with what was read.
class ReviewCard extends ConsumerStatefulWidget {
  const ReviewCard(this.item, {super.key});

  final ReviewItem item;

  @override
  ConsumerState<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<ReviewCard> {
  /// Once tapped, a second tap must not cancel the next payment like it.
  bool _cancelling = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final balances = ref.watch(balancesProvider).value ?? [];
    final account = balances
        .where((b) => b.account.id == item.accountId)
        .firstOrNull
        ?.account;
    String money(Money m) => isolate(
      moneyLine(m, locale, arabicIndic: ref.arabicIndic, marks: ref.marks),
    );
    String day(CalendarDay d) => formatDay(
      DateTime(d.year, d.month, d.day),
      locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    final amount = item.money;
    // A line typed outside Qirsh, not a message (ADR 0067).
    final typed = item.reason == ReviewReason.typed;
    String kindName(MessageKind? kind) => kind == null
        ? context.tr('reviewUnknown')
        : messageKindName(context, kind);
    final suggestion = item.suggestion;
    final last = ref.watch(bankWordingsProvider).value?[item.wording];
    final about = CalendarDay.parse(item.day);
    final reversal = item.reason == ReviewReason.reversal;
    final cancels = reversal && amount != null
        ? paymentLike(
            [
              ...ref.watch(entryItemsProvider).value ?? const [],
              ...ref.watch(pendingEntriesProvider).value ?? const [],
            ],
            amount,
            by: about,
            accountId: item.accountId,
          )
        : null;
    Future<void> remove() => saveOrShowError(context, () async {
      final answers = ref.read(savedAnswersRepositoryProvider);
      final reviews = ref.read(reviewItemsRepositoryProvider);
      if (item.wording case final wording?) {
        await answers.rememberWording(wording, null, accountId: item.accountId);
      }
      await reviews.remove(item.id);
    });
    final currency =
        item.currency ?? ref.watch(settingsProvider).value?.defaultCurrency;
    // Where the form starts when the message didn't say: not with cash, which
    // no bank writes about. A typed line means cash, as in quick entry.
    final start =
        account ??
        (typed
            ? balances
                  .where(
                    (b) =>
                        b.account.isDefault && b.account.currency == currency,
                  )
                  .firstOrNull
                  ?.account
            : null) ??
        balances
            .where(
              (b) =>
                  b.account.type != AccountType.cashWallet &&
                  b.account.currency ==
                      (item.currency ??
                          suggestion?.amount?.currency ??
                          b.account.currency),
            )
            .firstOrNull
            ?.account ??
        balances
            .where((b) => b.account.type != AccountType.cashWallet)
            .firstOrNull
            ?.account ??
        balances.where((b) => b.account.isDefault).firstOrNull?.account ??
        balances.firstOrNull?.account;
    void open(Account start) => Navigator.of(context).push(
      MotionPageRoute<void>(
        builder: (_) => AddEntryScreen(account: start, review: item),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NavRow(
              icon: typed ? Icons.edit_outlined : Icons.help_outline,
              onTap: typed && start != null ? () => open(start) : null,
              title: typed
                  ? item.suggestedTitle ?? context.tr('typedLine')
                  : item.kind == null && amount == null && account == null
                  ? context.tr('reviewUnclassified')
                  : kindName(item.kind),
              subtitle: [
                if (amount != null) money(amount),
                day(about),
                if (item.localTime case final time?) isolate(ref.digits(time)),
                if (account != null) accountPickerName(context, account),
              ].join(' · '),
              chevron: false,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                [
                  context.tr('reviewReason.${item.reason.name}'),
                  if (cancels != null)
                    context.tr(
                      'reversalOf',
                      args: [
                        isolate(cancels.title),
                        money(cancels.paid),
                        day(cancels.paidDate),
                      ],
                    )
                  else if (reversal)
                    context.tr('reversalOfNone'),
                ].join(' '),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            if (last != null && last.matches > 0)
              Padding(
                key: const Key('lastTime'),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Text(
                  last.kind == null
                      ? context.tr('savedAnswers.dropSuggested')
                      : context.tr(
                          'savedAnswers.lastTime',
                          args: [kindName(last.kind)],
                        ),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else if (!typed && (item.message != null || suggestion != null))
              Padding(
                key: const Key('modelSuggestion'),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Text(
                  suggestion == null
                      ? context.tr('models.asking')
                      : context.tr(
                          'models.suggests',
                          args: [
                            [
                              if (suggestion.kind != null)
                                kindName(suggestion.kind),
                              if (suggestion.amount case final amount?)
                                money(amount),
                              if (suggestion.title case final title?)
                                isolate(title),
                            ].join(' · '),
                          ],
                        ),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  TextButton(
                    key: const Key('dismissReview'),
                    onPressed: remove,
                    child: Text(
                      context.tr(cancels == null ? 'dismiss' : 'keepPayment'),
                    ),
                  ),
                  if (cancels != null)
                    PillButton(
                      key: const Key('cancelPayment'),
                      label: context.tr('cancelPayment'),
                      compact: true,
                      onPressed: _cancelling
                          ? null
                          : () async {
                              final repo = ref.read(
                                reviewItemsRepositoryProvider,
                              );
                              setState(() => _cancelling = true);
                              if (await deleteEntryWithUndo(
                                context,
                                ref,
                                cancels.id,
                              )) {
                                await repo.remove(item.id);
                              }
                              if (mounted) setState(() => _cancelling = false);
                            },
                    )
                  else if (!reversal && start != null)
                    PillButton(
                      key: const Key('addFromReview'),
                      label: context.tr('addEntry'),
                      compact: true,
                      onPressed: () => open(start),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
