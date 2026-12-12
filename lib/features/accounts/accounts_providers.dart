import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/providers.dart';

/// Every Debit Card, live.
final debitCardsProvider = StreamProvider<List<DebitCard>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchDebitCards(),
);

/// The Debit Cards of one Bank Account, live.
final debitCardsFor = Provider.family<List<DebitCard>, String>(
  (ref, bankAccountId) => [
    for (final d in ref.watch(debitCardsProvider).value ?? <DebitCard>[])
      if (d.bankAccountId == bankAccountId) d,
  ],
);
