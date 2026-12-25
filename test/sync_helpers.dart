import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/phone_sync.dart';
import 'package:qirsh/data/sync_link.dart' show syncPatience;
import 'package:qirsh/features/sync/sync_phone.dart';

/// A phone whose camera sees what a test says it does.
class FakeSyncPhone implements SyncPhone {
  ValueChanged<String>? onCode;
  VoidCallback? onNoCamera;
  bool screenOn = false;
  int settingsOpened = 0;

  @override
  Widget scanner({
    required ValueChanged<String> onCode,
    required VoidCallback onNoCamera,
  }) {
    this.onCode = onCode;
    this.onNoCamera = onNoCamera;
    return const SizedBox.shrink(key: Key('camera'));
  }

  @override
  Future<void> keepScreenOn(bool on) async => screenOn = on;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// A code as the other phone shows it.
final syncInvite = Invite(const ['192.168.1.20'], 40123, Uint8List(32));

/// A Sync a test plays the other phone of: it tells the steps, asks for
/// secrets and says how it ends.
class FakePhoneSync implements PhoneSync {
  /// Thrown instead of showing a code.
  Object? cannotShow;

  /// The Syncs so far, the last one running.
  final talks = <FakeTalk>[];
  FakeTalk get talk => talks.last;

  @override
  Future<ShownSync> show({
    required bool oneWay,
    List<String>? addresses,
    InternetAddress? bind,
    Duration patience = syncPatience,
  }) async {
    if (cannotShow case final problem?) throw problem;
    talks.add(FakeTalk(oneWay: oneWay));
    return FakeShown(talk);
  }

  @override
  Future<MergeResult> join(
    Invite invite, {
    required Future<bool> Function({required bool oneWay}) start,
    required AskSecret askSecret,
    Future<void>? stop,
    void Function(SyncStep step)? onStep,
  }) async {
    final talk = FakeTalk(oneWay: false)
      ..start = start
      ..ask = askSecret
      ..step = onStep!;
    talks.add(talk);
    unawaited(stop!.then((_) => talk.cancel()));
    return (await talk.end.future)!;
  }
}

class FakeTalk {
  FakeTalk({required this.oneWay});

  /// What the phone that shows the code picked.
  final bool oneWay;
  late Future<bool> Function({required bool oneWay}) start;
  late AskSecret ask;
  late void Function(SyncStep step) step;
  final end = Completer<MergeResult?>();
  bool stopped = false;

  void fails(SyncProblem problem) => end.completeError(SyncException(problem));

  void cancel() {
    if (end.isCompleted) return;
    stopped = true;
    fails(SyncProblem.cancelled);
  }
}

class FakeShown implements ShownSync {
  FakeShown(this.talk);

  final FakeTalk talk;

  @override
  Invite get invite => syncInvite;

  @override
  Future<MergeResult?> sync({
    required AskSecret askSecret,
    void Function(SyncStep step)? onStep,
  }) {
    talk
      ..ask = askSecret
      ..step = onStep!;
    return talk.end.future;
  }

  @override
  Future<void> close() async => talk.cancel();
}
