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

  static final _id = stableId('settings');

  /// The user's settings, or null until onboarding is finished.
  Stream<AppSetting?> watch() => (_db.select(
    _db.appSettings,
  )..where((s) => s.id.equals(_id) & s.deleted.not())).watchSingleOrNull();

  /// Saves the Default Currency and creates its Cash Wallet. The language is
  /// a device preference and isn't saved here (ADR 0011).
  Future<void> completeOnboarding({required String defaultCurrency}) async {
    if (!Money.currencies.contains(defaultCurrency)) {
      throw ArgumentError.value(defaultCurrency, 'defaultCurrency');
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
              // On from the start; Settings turns it off (ADR 0012).
              locationBasedCurrency: const Value(true),
            ),
          );
    });
  }

  /// Sets the Display Currency, or clears it with null. It must be a currency
  /// other than the Default Currency.
  Future<void> setDisplayCurrency(String? currency) async {
    final settings = await (_db.select(
      _db.appSettings,
    )..where((s) => s.id.equals(_id))).getSingle();
    if (currency != null &&
        (!Money.currencies.contains(currency) ||
            currency == settings.defaultCurrency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    await (_db.update(_db.appSettings)..where((s) => s.id.equals(_id))).write(
      AppSettingsCompanion(
        displayCurrency: Value(currency),
        hlc: Value(_hlc.stamp()),
      ),
    );
  }

  /// Changes the Default Currency and makes its Cash Wallet. Entries keep the
  /// rate they were saved with (ADR 0004). A Display Currency equal to the new
  /// one is cleared, as the two must differ.
  Future<void> setDefaultCurrency(String currency) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    await _db.transaction(() async {
      await _accounts.ensureCashWallet(currency);
      final settings = await (_db.select(
        _db.appSettings,
      )..where((s) => s.id.equals(_id))).getSingle();
      // One write, one stamp: the Display Currency goes with the change.
      await (_db.update(_db.appSettings)..where((s) => s.id.equals(_id))).write(
        AppSettingsCompanion(
          defaultCurrency: Value(currency),
          displayCurrency: settings.displayCurrency == currency
              ? const Value(null)
              : const Value.absent(),
          hlc: Value(_hlc.stamp()),
        ),
      );
    });
  }

  /// Turns Location-Based Currency on or off. Synced; #21 acts on it.
  Future<void> setLocationBasedCurrency(bool on) =>
      (_db.update(_db.appSettings)..where((s) => s.id.equals(_id))).write(
        AppSettingsCompanion(
          locationBasedCurrency: Value(on),
          hlc: Value(_hlc.stamp()),
        ),
      );
}
