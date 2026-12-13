import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/entry_item.dart';

/// The Inbox: Pending Entries, live (ADR 0022).
final pendingEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchPending(),
);

/// How many Entries are Pending: the Inbox badge.
final pendingCountProvider = FutureProvider<int>(
  (ref) async => (await ref.watch(pendingEntriesProvider.future)).length,
);
