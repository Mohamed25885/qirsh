import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/providers.dart';

/// Every Debit Card, live.
final debitCardsProvider = StreamProvider<List<DebitCard>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchDebitCards(),
);
