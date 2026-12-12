import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/providers.dart';

/// The user's settings, live. Null until onboarding is finished.
final settingsProvider = StreamProvider<AppSetting?>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);
