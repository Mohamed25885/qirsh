import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../../data/providers.dart';

/// Every Account with its balance, live.
final balancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchBalances(),
);
