import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/sms.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/snackbars.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../inbox/bank_messages.dart';

/// Bank Messages (canvas `BankMessages`, Android): the switch that lets
/// Qirsh read bank SMS, and the Watched Senders.
class BankMessagesScreen extends ConsumerWidget {
  const BankMessagesScreen({super.key});

  Future<void> _set(BuildContext context, WidgetRef ref, bool on) async {
    if (!on) {
      await ref.read(bankSmsProvider.notifier).set(false);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final refused = context.tr('smsRefused');
    if (!await ref.read(bankMessagesProvider).turnOn()) {
      showInfoSnackbar(messenger, refused);
    }
    ref.invalidate(bankSmsWorksProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(bankSmsWorksProvider).value ?? false;
    final watched = ref.watch(watchedSendersProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('bankMessages'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(context.tr('bankMessagesIntro')),
          ),
          InsetGroupedRows(
            children: [
              ToggleRow(
                key: const Key('bankSms'),
                icon: Icons.sms_outlined,
                title: context.tr('bankSms'),
                subtitle: context.tr('bankSmsHint'),
                value: on,
                onChanged: (on) => _set(context, ref, on),
              ),
              NavRow(
                key: const Key('watchedSenders'),
                icon: Icons.sell_outlined,
                title: context.tr('watchedSenders'),
                subtitle: watched.isEmpty
                    ? context.tr('watchedNone')
                    : [
                        ref.digits(
                          context.plural('watchedCount', watched.length),
                        ),
                        watched.map(isolate).join(', '),
                      ].join(' · '),
                enabled: on,
                onTap: on
                    ? () => Navigator.of(context).push(
                        MotionPageRoute<void>(
                          builder: (_) => const WatchedSendersScreen(),
                        ),
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.lock_outline,
            text: context.tr('bankMessagesPrivacy'),
          ),
        ],
      ),
    );
  }
}

/// How many SMS each sender sent in the last 30 days, most first. Counted
/// again every few seconds, so one that comes while the list is open joins it.
final _smsSendersProvider = FutureProvider.autoDispose<Map<String, int>>((
  ref,
) async {
  final again = Timer(const Duration(seconds: 5), ref.invalidateSelf);
  ref.onDispose(again.cancel);
  final month = ref
      .read(clockProvider)()
      .subtract(const Duration(days: 30));
  final counts = <String, int>{};
  for (final m in await ref.watch(smsInboxProvider).since(month)) {
    counts[m.sender] = (counts[m.sender] ?? 0) + 1;
  }
  return Map.fromEntries(
    counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );
});

/// Picks the Watched Senders (canvas `WatchedSenders`). Nothing changes until
/// Done.
class WatchedSendersScreen extends ConsumerStatefulWidget {
  const WatchedSendersScreen({super.key});

  @override
  ConsumerState<WatchedSendersScreen> createState() =>
      _WatchedSendersScreenState();
}

class _WatchedSendersScreenState extends ConsumerState<WatchedSendersScreen> {
  late final Set<String> _picked = {
    ...?ref.read(watchedSendersProvider).value,
  };
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(_smsSendersProvider).value ?? const {};
    final query = _search.text.trim().toLowerCase();
    final senders = [
      // One picked long ago can still be unpicked.
      for (final s in {...counts.keys, ..._picked})
        if (s.toLowerCase().contains(query)) s,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('watchedSenders'))),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      InfoBanner(
                        icon: Icons.info_outline,
                        text: context.tr('watchedNote'),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const Key('senderSearch'),
                        controller: _search,
                        decoration: InputDecoration(
                          hintText: context.tr('searchSenders'),
                          prefixIcon: const Icon(Icons.search),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      SectionCaption(context.tr('smsSenders')),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverList.builder(
                    itemCount: senders.length,
                    itemBuilder: (context, i) => CheckboxListTile(
                      key: Key('sender:${senders[i]}'),
                      value: _picked.contains(senders[i]),
                      title: Text(isolate(senders[i])),
                      subtitle: Text(
                        ref.digits(
                          context.plural(
                            'messageCount',
                            counts[senders[i]] ?? 0,
                          ),
                        ),
                      ),
                      onChanged: (on) => setState(
                        () => on!
                            ? _picked.add(senders[i])
                            : _picked.remove(senders[i]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: PillButton(
                key: const Key('sendersDone'),
                label: context.tr('done'),
                onPressed: () async {
                  final saved = await saveOrShowError(
                    context,
                    () => ref.read(watchedSendersProvider.notifier).set(_picked),
                  );
                  if (saved && context.mounted) Navigator.of(context).pop();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
