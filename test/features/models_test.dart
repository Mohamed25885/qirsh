import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/model_downloader.dart';
import 'package:qirsh/core/phone_room.dart';
import 'package:qirsh/core/widgets/projected_bar.dart';
import 'package:qirsh/data/model_store.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/on_device_model.dart';
import 'package:qirsh/features/models/model_controller.dart';
import 'package:qirsh/features/models/models_screen.dart';
import 'package:qirsh/features/settings/settings_screen.dart';

import '../helpers.dart';
import '../model_helpers.dart';
import '../widget_helpers.dart';

void main() {
  late Directory phone;
  late FakeModelDownloader downloads;
  late ProviderContainer c;

  setUp(() {
    phone = Directory.systemTemp.createTempSync('qirsh_models');
    downloads = FakeModelDownloader();
    addTearDown(() => phone.deleteSync(recursive: true));
  });

  Future<void> start(
    WidgetTester tester, {
    bool beta = true,
    bool arabic = false,
    PhoneRoom room = roomyPhone,
    OnDeviceModel model = smallModel,
  }) async {
    c = makeContainer(
      overrides: [
        modelDownloaderProvider.overrideWithValue(downloads),
        modelStoreProvider.overrideWithValue(ModelStore(() async => phone)),
        offeredModelProvider.overrideWithValue(model),
        phoneRoomProvider.overrideWith((_) async => room),
      ],
    );
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'modelBeta': beta, if (arabic) 'locale': 'ar'},
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const ModelsScreen()));
    await settle(tester);
  }

  /// Real files and the check on another isolate need real time.
  Future<void> wait(WidgetTester tester, ModelStep step) async {
    for (var i = 0; i < 100 && c.read(modelProvider).step != step; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await settle(tester);
    expect(c.read(modelProvider).step, step);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('off at first, with nothing to download', (tester) async {
    await start(tester, beta: false);
    expect(find.byKey(const Key('modelDownload')), findsNothing);
    await tap(tester, find.byKey(const Key('modelBeta')));
    expect(c.read(modelBetaProvider).value, isTrue);
    await tester.scrollUntilVisible(find.text('Small 1'), 150);
    expect(find.text('Licence: \u2068Apache-2.0\u2069'), findsOneWidget);
  });

  for (final arabic in [false, true]) {
    testWidgets('from the download to ready (${arabic ? 'ar' : 'en'})', (
      tester,
    ) async {
      await start(tester, arabic: arabic);
      if (arabic) expectRtl(tester, ModelsScreen);
      await tap(tester, find.byKey(const Key('modelDownload')));
      expect(downloads.calls, ['Wi-Fi only', 'start']);
      expect(c.read(modelProvider).step, ModelStep.waiting);

      downloads.tell(TransferStep.running, 0.425);
      await settle(tester);
      expect(
        find.text(arabic ? 'جارٍ التنزيل · 42%' : 'Downloading · 42%'),
        findsOneWidget,
      );
      expect(
        tester.widget<ProjectedBar>(find.byType(ProjectedBar)).confirmed,
        0.425,
      );

      downloadInto(phone, smallModelBytes);
      downloads.tell(TransferStep.arrived);
      await wait(tester, ModelStep.ready);
      expect(find.text(arabic ? 'جاهز' : 'Ready'), findsOneWidget);
    });
  }

  testWidgets('pausing keeps what arrived, and it goes on', (tester) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('modelDownload')));
    downloads.tell(TransferStep.running, 0.5);
    await settle(tester);
    await tap(tester, find.text('Pause'));
    expect(c.read(modelProvider), (step: ModelStep.paused, part: 0.5));
    await tap(tester, find.text('Resume'));
    expect(downloads.calls, ['Wi-Fi only', 'start', 'pause', 'resume']);
  });

  testWidgets('one that can\'t go on starts over', (tester) async {
    downloads.resumes = false;
    await start(tester);
    downloads.tell(TransferStep.failed);
    await settle(tester);
    await tap(tester, find.text('Retry'));
    expect(downloads.calls, ['resume', 'cancel', 'Wi-Fi only', 'start']);
  });

  testWidgets('a damaged file is deleted and said so', (tester) async {
    await start(tester);
    downloadInto(phone, [1, 2, 3]);
    downloads.tell(TransferStep.arrived);
    await wait(tester, ModelStep.damaged);
    await tester.scrollUntilVisible(
      find.text("The downloaded file is damaged"),
      150,
    );
    expect(Directory('${phone.path}/$modelFolder').listSync(), isEmpty);
  });

  testWidgets('one that arrived while Qirsh was closed is checked', (
    tester,
  ) async {
    downloadInto(phone, smallModelBytes);
    await start(tester);
    await wait(tester, ModelStep.ready);
  });

  testWidgets('any connection, once the user says so', (tester) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('modelWifiOnly')));
    await tap(tester, find.byKey(const Key('modelDownload')));
    expect(downloads.calls, ['any connection', 'any connection', 'start']);
    expect(find.text('Waiting for a connection'), findsOneWidget);
  });

  testWidgets('too little memory is said before a download', (tester) async {
    await start(
      tester,
      room: (runsModels: true, memory: 3900000000, freeSpace: 90000000000),
    );
    await tap(tester, find.byKey(const Key('modelDownload')));
    expect(
      find.text('It needs more memory than this phone has.'),
      findsOneWidget,
    );
    expect(downloads.calls, isEmpty);
  });

  testWidgets('too little space is said, with how much it takes', (
    tester,
  ) async {
    await start(
      tester,
      model: betaModel,
      room: (runsModels: true, memory: 8000000000, freeSpace: 2600000000),
    );
    await tap(tester, find.byKey(const Key('modelDownload')));
    expect(find.textContaining('It needs 3.0 GB free'), findsOneWidget);
    expect(downloads.calls, isEmpty);
  });

  testWidgets('deleting asks first', (tester) async {
    downloadInto(phone, smallModelBytes);
    await start(tester);
    await wait(tester, ModelStep.ready);
    await tap(tester, find.text('Delete'));
    expect(find.text('Delete the model?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await wait(tester, ModelStep.none);
    expect(Directory('${phone.path}/$modelFolder').existsSync(), isFalse);
  });

  testWidgets('turning the beta off pauses a download', (tester) async {
    await start(tester);
    downloads.tell(TransferStep.running, 0.5);
    await settle(tester);
    await tap(tester, find.byKey(const Key('modelBeta')));
    expect(downloads.calls, ['pause']);
  });

  testWidgets('one paused before a restart shows what is here, and can go', (
    tester,
  ) async {
    halfInto(phone, [97]);
    await start(tester, beta: false);
    downloads.tell(TransferStep.paused);
    for (var i = 0; i < 50 && c.read(modelProvider).part == 0; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(c.read(modelProvider).part, closeTo(1 / 3, 0.001));
    await tap(tester, find.text('Delete'));
    await tester.tap(find.text('Delete').last);
    await wait(tester, ModelStep.none);
    expect(Directory('${phone.path}/$modelFolder').existsSync(), isFalse);
  });

  testWidgets('cancelled from the notification, it can start again', (
    tester,
  ) async {
    await start(tester);
    downloads.tell(TransferStep.running, 0.5);
    await settle(tester);
    downloads.tell(TransferStep.cancelled);
    await settle(tester);
    expect(c.read(modelProvider), (step: ModelStep.none, part: 0));
    await tap(tester, find.byKey(const Key('modelDownload')));
    expect(downloads.calls, ['Wi-Fi only', 'start']);
  });

  testWidgets('changing the connection reaches a waiting download', (
    tester,
  ) async {
    await start(tester);
    downloads.tell(TransferStep.waiting);
    await settle(tester);
    await tap(tester, find.byKey(const Key('modelWifiOnly')));
    expect(downloads.calls, ['any connection']);
  });

  testWidgets('half a download that waits outlives the beta', (tester) async {
    await start(tester);
    downloads.tell(TransferStep.running, 0.5);
    downloads.tell(TransferStep.waiting);
    await settle(tester);
    await tap(tester, find.byKey(const Key('modelBeta')));
    expect(downloads.calls, isEmpty);
    expect(c.read(modelProvider).step, ModelStep.waiting);
  });

  testWidgets('a retry with no room left says so', (tester) async {
    downloads.resumes = false;
    await start(
      tester,
      room: (runsModels: true, memory: 8000000000, freeSpace: 1),
    );
    downloads.tell(TransferStep.failed);
    await settle(tester);
    await tap(tester, find.text('Retry'));
    await tester.scrollUntilVisible(
      find.byKey(const Key('modelObstacle')),
      150,
    );
    expect(downloads.calls, ['resume', 'cancel']);
  });

  testWidgets('Settings leads there and says the beta is off', (tester) async {
    await start(tester, beta: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first)
      ..pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
    await settle(tester);
    await tap(tester, find.byKey(const Key('settingsModels')));
    expect(find.byType(ModelsScreen), findsOneWidget);
  });

  test('what a phone doesn\'t say is no reason to refuse', () {
    const unknown = (runsModels: true, memory: null, freeSpace: null);
    expect(obstacleTo(betaModel, unknown), isNull);
    expect(obstacleTo(betaModel, roomyPhone), isNull);
    expect(
      obstacleTo(betaModel, (runsModels: false, memory: null, freeSpace: null)),
      ModelObstacle.phone,
    );
  });
}
