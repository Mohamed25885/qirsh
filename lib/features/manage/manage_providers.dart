import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../data/providers.dart';

/// How many live Entries each Category has, by Category id.
final categoryEntryCountsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchEntryCounts(),
);

/// How many live Entries carry each Tag, by Tag id.
final tagEntryCountsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(tagsRepositoryProvider).watchEntryCounts(),
);

/// "14 Entries", in the phone's digits.
String entryCountText(BuildContext context, WidgetRef ref, int n) =>
    ref.digits(context.plural('entryCount', n));
