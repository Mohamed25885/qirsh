import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/device_secrets.dart';
import 'data/database.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final secrets = await loadDeviceSecrets();
  final dir = await getApplicationSupportDirectory();
  final db = AppDatabase.encrypted(
    key: secrets.databaseKey,
    file: File('${dir.path}/qirsh.db'),
  );
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        hlcNodeProvider.overrideWithValue(secrets.hlcNode),
      ],
      child: const QirshApp(),
    ),
  );
}
