import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../data/providers.dart';
import '../../data/reading_jobs_repository.dart';
import '../../domain/receipt_reading.dart';
import '../entries/add_entry_screen.dart';
import 'reading_queue.dart';

/// Opens the Add form with what was read of [job], for the user to fill in.
Future<void> openReadJob(
  BuildContext context,
  WidgetRef ref,
  ReadingJob job,
) async {
  final balances = await ref.read(balancesProvider.future);
  final currency = job.draft.currency;
  final start =
      balances
          .where((b) => b.account.isDefault && b.account.currency == currency)
          .firstOrNull ??
      balances.where((b) => b.account.isDefault).firstOrNull ??
      balances.firstOrNull;
  if (start == null || !context.mounted) return;
  await Navigator.of(context).push(
    MotionPageRoute<void>(
      builder: (_) => AddEntryScreen(account: start.account, read: job),
    ),
  );
}

/// One receipt in the Inbox that isn't an Entry yet (ADR 0061): being read,
/// with its step and Cancel, or needing the user.
class ReadingCard extends ConsumerWidget {
  const ReadingCard(this.job, {super.key});

  final ReadingJob job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(readingNowProvider);
    final waiting = job.state == ReadingState.waiting;
    Future<void> remove() => saveOrShowError(
      context,
      () => ref.read(readingJobsRepositoryProvider).remove(job.id),
    );
    void type() => openReadJob(context, ref, job);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Read aloud when the step changes.
            Semantics(
              liveRegion: waiting,
              child: NavRow(
                icon: Icons.receipt_long_outlined,
                title: context.tr(
                  'reading.${readingWords(job.state, job.draft)}Title',
                ),
                subtitle: context.tr(
                  waiting
                      ? now?.id == job.id
                            ? 'reading.step.${now?.step?.name ?? 'starting'}'
                            : 'reading.step.queued'
                      : 'reading.${readingWords(job.state, job.draft)}Body',
                ),
                chevron: false,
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
                    key: const Key('removeReading'),
                    onPressed: remove,
                    child: Text(context.tr(waiting ? 'cancel' : 'discard')),
                  ),
                  if (job.state == ReadingState.nothing) ...[
                    TextButton(
                      key: const Key('typeReading'),
                      onPressed: type,
                      child: Text(context.tr('reading.typeIt')),
                    ),
                    PillButton(
                      key: const Key('retryReading'),
                      label: context.tr('reading.tryAgain'),
                      compact: true,
                      onPressed: () => saveOrShowError(
                        context,
                        () => ref.read(readingQueueProvider).retry(job.id),
                      ),
                    ),
                  ],
                  if (job.state == ReadingState.partial)
                    PillButton(
                      key: const Key('fillReading'),
                      label: context.tr(
                        job.draft.other == null
                            ? 'reading.fillIn'
                            : 'reading.check',
                      ),
                      compact: true,
                      onPressed: type,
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
