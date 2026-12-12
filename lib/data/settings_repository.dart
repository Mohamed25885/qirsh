import 'package:drift/drift.dart';

import '../domain/hlc.dart';
import '../domain/money.dart';
import 'accounts_repository.dart';
import 'database.dart';
import 'tables.dart';

class SettingsRepository {
  SettingsRepository(this._db, this._hlc, this._accounts);

  final AppDatabase _db;
  final HlcClock _hlc;
  final AccountsRepository _accounts;

  static const languages = ['ar', 'en'];
  static final _id = stableId('settings');

  /// The user's settings, or null until onboarding is finished.
  Stream<AppSetting?> watch() => (_db.select(
    _db.appSettings,
  )..where((s) => s.id.equals(_id) & s.deleted.not())).watchSingleOrNull();

  /// Saves the first-launch choices and creates the Cash Wallet in
  /// [defaultCurrency].
  Future<void> completeOnboarding({
    required String defaultCurrency,
    required String language,
  }) async {
    if (!Money.currencies.contains(defaultCurrency)) {
      throw ArgumentError.value(defaultCurrency, 'defaultCurrency');
    }
    if (!languages.contains(language)) {
      throw ArgumentError.value(language, 'language');
    }
    await _db.transaction(() async {
      await _accounts.ensureCashWallet(defaultCurrency);
      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              id: _id,
              hlc: _hlc.stamp(),
              defaultCurrency: defaultCurrency,
              language: language,
            ),
          );
    });
  }
}
