import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart' show isolate;
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/bank_wording.dart';
import '../inbox/inbox_providers.dart';
import '../inbox/review_card.dart';

final _layoutsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(savedAnswersRepositoryProvider).watchLayouts(),
);

/// Saved answers (ADR 0066): what the user showed Qirsh about receipts and
/// Bank Messages, to forget one by one or all at once.
class SavedAnswersScreen extends ConsumerWidget {
  const SavedAnswersScreen({super.key});

  Future<void> _forgetAll(BuildContext context, WidgetRef ref) async {
    final sure = await showConfirmSheet(
      context,
      title: context.tr('savedAnswers.forgetAllTitle'),
      message: context.tr('savedAnswers.forgetAllNote'),
      confirmLabel: context.tr('savedAnswers.forgetAll'),
      cancelLabel: context.tr('cancel'),
    );
    if (!sure || !context.mounted) return;
    await saveOrShowError(
      context,
      () => ref.read(savedAnswersRepositoryProvider).forgetAll(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final layouts = ref.watch(_layoutsProvider).value;
    final wordings = ref.watch(bankWordingsProvider).value;
    final accounts = {
      for (final b in ref.watch(balancesProvider).value ?? const [])
        b.account.id: b.account,
    };
    String say(String key, [List<String>? args]) =>
        ref.digits(context.tr('savedAnswers.$key', args: args));
    String state(int matches) => matches >= answersToLearn
        ? say('learned')
        : matches == 0
        ? say('asksAgain')
        : say('suggested', ['$matches', '$answersToLearn']);
    // In the order they are printed.
    String columns(ReceiptLayout l) {
      final numbers = [
        for (var i = 0; i < l.shape.length; i++)
          say(
            i == l.total
                ? 'total'
                : i == l.quantity
                ? 'quantity'
                : l.shape.length > 3
                ? 'other'
                : 'price',
          ),
      ];
      return ([
        ...numbers,
      ]..insert('<'.allMatches(l.shape).length, say('name'))).join(say('join'));
    }

    final empty =
        layouts != null &&
        wordings != null &&
        layouts.isEmpty &&
        wordings.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('savedAnswers.title'))),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              say(empty ? 'none' : 'intro'),
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (layouts != null && layouts.isNotEmpty) ...[
              SectionCaption(say('receipts')),
              InsetGroupedRows(
                children: [
                  for (final l in layouts)
                    _AnswerRow(
                      id: l.id,
                      title: isolate(l.shop),
                      subtitle: '${columns(l)} · ${state(l.matches)}',
                    ),
                ],
              ),
            ],
            if (wordings != null && wordings.isNotEmpty) ...[
              SectionCaption(context.tr('bankMessages')),
              InsetGroupedRows(
                children: [
                  for (final w in wordings.values)
                    _AnswerRow(
                      id: w.id,
                      title: switch (accounts[w.accountId]) {
                        final account? => accountPickerName(context, account),
                        null => say('someAccount'),
                      },
                      subtitle: [
                        if (w.kind case final kind?)
                          messageKindName(context, kind)
                        else
                          say('notTransaction'),
                        // One that was no transaction is always shown.
                        w.kind == null && w.matches >= answersToLearn
                            ? say('suggested', [
                                '$answersToLearn',
                                '$answersToLearn',
                              ])
                            : state(w.matches),
                      ].join(' · '),
                    ),
                ],
              ),
            ],
            if (!empty && layouts != null && wordings != null) ...[
              const SizedBox(height: 24),
              DeletePillButton(
                key: const Key('forgetAll'),
                label: context.tr('savedAnswers.forgetAll'),
                onPressed: () => _forgetAll(context, ref),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One saved answer, with a bin.
class _AnswerRow extends ConsumerWidget {
  const _AnswerRow({
    required this.id,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    key: Key('answer.$id'),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: IconButton(
      key: Key('forget.$id'),
      tooltip: context.tr('savedAnswers.forget'),
      icon: Icon(
        Icons.delete_outline,
        color: Theme.of(context).colorScheme.error,
      ),
      onPressed: () => saveOrShowError(
        context,
        () => ref.read(savedAnswersRepositoryProvider).forget(id),
      ),
    ),
  );
}
