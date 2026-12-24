import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app_lock.dart';
import 'core/device_secrets.dart';
import 'data/backup_repository.dart';
import 'data/database.dart';
import 'data/providers.dart';
import 'features/app_lock/app_lock_providers.dart';
import 'features/inbox/incoming.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // First: a share nobody listens for ends up in the system log.
  final incoming = PluginIncomingSource();
  await EasyLocalization.ensureInitialized();
  // Western digits in Arabic dates too, the date picker's included
  // (docs/design/theme.md). Set before Material loads its date formats, which
  // it then keeps, so the picker doesn't follow the digits setting.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  final secrets = await loadDeviceSecrets();
  final dir = await getApplicationSupportDirectory();
  final file = File('${dir.path}/qirsh.db');
  final hasData = await file.exists();
  // An iPhone keeps the Keychain when an app is deleted: the old install's
  // Passphrase must not lock a new one's Backups.
  if (!hasData) await const SecureBackupStore().clear();
  final lock = await loadAppLock(const SecureAppLockStore(), hasData: hasData);
  final db = AppDatabase.encrypted(
    key: secrets.databaseKey,
    file: file,
    hlcNode: secrets.hlcNode,
  );
  LicenseRegistry.addLicense(
    () => Stream.fromFuture(
      rootBundle.loadString('assets/ocr/LICENSE'),
    ).map((text) => LicenseEntryWithLineBreaks(['PP-OCRv5'], text)),
  );
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        hlcNodeProvider.overrideWithValue(secrets.hlcNode),
        initialAppLockProvider.overrideWithValue(lock),
        incomingSourceProvider.overrideWithValue(incoming),
      ],
      child: const QirshApp(),
    ),
  );
}
