import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bank_notifications.dart';
import '../../core/device_preferences.dart';
import '../../core/shortcut_messages.dart';
import '../../core/sms.dart';
import '../../data/providers.dart';
import '../../domain/default_title.dart';
import '../../domain/message_reader.dart';
import 'inbox_providers.dart';

/// Whether bank SMS are read (off by default). A Device preference (ADR 0011):
/// the permission is this phone's too.
final bankSmsProvider = boolPreference('bankSms', false);

/// Whether banking apps' notifications are read (off by default), for the same
/// reason a Device preference.
final bankNotificationsOnProvider = boolPreference('bankNotifications', false);

/// How an app is kept among the Watched Senders, apart from the SMS senders.
const _app = 'app:';
String watchedApp(String package) => '$_app$package';

/// The package of a Watched Sender that is an app; null for an SMS sender.
String? appOf(String watched) =>
    watched.startsWith(_app) ? watched.substring(_app.length) : null;

/// The senders whose SMS and the apps whose notifications are read. Each kind
/// is on its own: picking an app says nothing about SMS (ADR 0059). None means every message passes the
/// money check first (ADR 0033).
final watchedSendersProvider =
    AsyncNotifierProvider<PhonePreference<Set<String>>, Set<String>>(
      () => PhonePreference(
        'watchedSenders',
        const {},
        decode: (saved) => {...(jsonDecode(saved as String) as List).cast()},
        encode: (senders) => jsonEncode([...senders]),
      ),
    );

/// Whether bank SMS are on and the phone still allows it.
final bankSmsWorksProvider = FutureProvider.autoDispose<bool>(
  (ref) async =>
      await ref.watch(bankSmsProvider.future) &&
      await ref.watch(smsInboxProvider).allowed(),
);

/// Whether they are on and the phone still allows it.
final bankNotificationsWorkProvider = FutureProvider.autoDispose<bool>(
  (ref) async =>
      await ref.watch(bankNotificationsOnProvider.future) &&
      await ref.watch(bankNotificationsProvider).allowed(),
);

/// Whether Bank Messages are read in either way.
final bankMessagesWorkProvider = Provider.autoDispose<bool>(
  (ref) =>
      (ref.watch(bankSmsWorksProvider).value ?? false) ||
      (ref.watch(bankNotificationsWorkProvider).value ?? false),
);

/// One message to read: [watched] is what the user picks to have it read, and
/// [done] marks it as read. An SMS read before has no [done], and is there
/// only to know a message that was sent twice.
typedef _Message = ({Sms sms, String watched, Future<void> Function()? done});

/// Reads the bank SMS and notifications that came since it last did, each time
/// Qirsh opens. SMS wait in the phone's own store (ADR 0058), notifications in
/// an encrypted one of Qirsh's (ADR 0059).
class BankMessages {
  BankMessages(this._ref);

  final Ref _ref;
  static const _readUntil = 'bankSmsReadUntil';

  /// The same text from the same sender this close together is one message
  /// (ADR 0033).
  static const _sameMessage = Duration(minutes: 2);

  Future<void>? _running;

  /// Asks for the permission and reads what comes from now on. False when the
  /// user said no.
  Future<bool> turnOn() async {
    if (!await _ref.read(smsInboxProvider).ask()) return false;
    // SMS that wait as the Messages app's notifications are read as SMS now, so
    // the reading starts just before the oldest of them (ADR 0059).
    final waiting = await _ref.read(bankNotificationsProvider).waiting();
    final oldest = [
      for (final n in waiting)
        if (n.app == null) n.message.at.subtract(const Duration(seconds: 5)),
      _ref.read(clockProvider)(),
    ].reduce((a, b) => a.isBefore(b) ? a : b);
    await _setReadUntil(oldest);
    await _ref.read(bankSmsProvider.notifier).set(true);
    return true;
  }

  /// Has notifications kept from now on, and opens Android's page to allow it
  /// when it isn't yet. False when the phone has no such page.
  Future<bool> turnOnNotifications() async {
    final phone = _ref.read(bankNotificationsProvider);
    await _ref.read(bankNotificationsOnProvider.notifier).set(true);
    await _watch(on: true);
    return await phone.allowed() || await phone.openSettings();
  }

  Future<void> turnOffNotifications() async {
    await _ref.read(bankNotificationsOnProvider.notifier).set(false);
    await _watch(on: false);
  }

  Future<void> setWatched(Set<String> senders) async {
    await _ref.read(watchedSendersProvider.notifier).set(senders);
    if (await _ref.read(bankNotificationsOnProvider.future)) {
      await _watch(on: true);
    }
  }

  Future<void> _watch({required bool on}) async {
    final apps = {
      for (final w in await _ref.read(watchedSendersProvider.future))
        ?appOf(w),
    };
    await _ref
        .read(bankNotificationsProvider)
        .watch(on: on, apps: apps.isEmpty ? null : apps);
  }

  Future<void> _setReadUntil(DateTime at) async => (await SharedPreferences
          .getInstance())
      .setInt(_readUntil, at.millisecondsSinceEpoch);

  /// Safe to call again while it runs. It never throws.
  Future<void> readNew(Translate tr) =>
      _running ??= _read(tr)
          .catchError(
            // Never the message itself.
            (Object e) => debugPrint('Reading Bank Messages failed: ${e.runtimeType}'),
          )
          .whenComplete(() => _running = null);

  Future<void> _read(Translate tr) async {
    final all =
        [
          ...await _newSms(),
          ...await _newNotifications(),
          ...await _newFromShortcuts(),
        ]
      ..sort((a, b) => a.sms.at.compareTo(b.sms.at));
    if (all.isEmpty) return;
    final watched = await _ref.read(watchedSendersProvider.future);
    bool isPicked(_Message m) {
      final picked = watched.where(
        (w) => (appOf(w) == null) == (appOf(m.watched) == null),
      );
      return picked.isEmpty || picked.contains(m.watched);
    }

    bool isCopy(_Message a, _Message b) =>
        a.sms.sender == b.sms.sender &&
        a.sms.at.difference(b.sms.at).abs() <= _sameMessage &&
        isSameText(a.sms.text, b.sms.text);

    // Only a message that is read can stand for its copies.
    final picked = all.where(isPicked).toList();
    final read = <_Message>[];
    final importer = _ref.read(textImporterProvider);
    for (final m in all) {
      final done = m.done;
      if (done == null) {
        if (picked.contains(m)) read.add(m);
        continue;
      }
      // Of two copies the whole one is read; of two alike, the first.
      final again =
          read.any((o) => isCopy(m, o)) ||
          picked.any(
            (o) => o.sms.text.length > m.sms.text.length && isCopy(m, o),
          );
      if (!again && picked.contains(m)) {
        final result = await importer.importMessage(
          m.sms.text,
          tr,
          at: m.sms.at,
          sender: m.sms.sender.isEmpty ? null : m.sms.sender,
        );
        // Not saved: it still waits, for the next time.
        if (result == ImportResult.failed || result == ImportResult.notReady) {
          return;
        }
        read.add(m);
      }
      await done();
    }
  }

  Future<List<_Message>> _newSms() async {
    if (!await _ref.read(bankSmsProvider.future)) return const [];
    final sms = _ref.read(smsInboxProvider);
    if (!await sms.allowed()) {
      // Taken back in Android's settings: off, so that allowing it again
      // later doesn't read what came meanwhile.
      await _ref.read(bankSmsProvider.notifier).set(false);
      return const [];
    }
    final saved = (await SharedPreferences.getInstance()).getInt(_readUntil);
    if (saved == null) return const [];
    final readUntil = DateTime.fromMillisecondsSinceEpoch(saved);
    return [
      // A little further back, to know a message that was sent twice.
      for (final m in await sms.since(readUntil.subtract(_sameMessage)))
        (
          sms: m,
          watched: m.sender,
          done: m.at.isAfter(readUntil) ? () => _setReadUntil(m.at) : null,
        ),
    ];
  }

  /// The iPhone's (ADR 0033). Its automation picks them, so they have no
  /// sender and no switch here.
  Future<List<_Message>> _newFromShortcuts() async {
    final shortcuts = _ref.read(shortcutMessagesProvider);
    return [
      for (final m in await shortcuts.waiting())
        (
          sms: Sms(sender: '', text: m.text, at: m.at),
          watched: '',
          done: () => shortcuts.remove(m.id),
        ),
    ];
  }

  Future<List<_Message>> _newNotifications() async {
    final phone = _ref.read(bankNotificationsProvider);
    final on = await _ref.read(bankNotificationsOnProvider.future);
    if (on && !await phone.allowed()) {
      await turnOffNotifications();
      return const [];
    }
    // Said again each time, so that the phone never keeps on what is off here.
    await _watch(on: on);
    if (!on) return const [];
    // The Messages app shows what is read as an SMS already.
    final sms = await _ref.read(smsInboxProvider).allowed();
    final messages = <_Message>[];
    for (final n in await phone.waiting()) {
      final app = n.app;
      if (app == null && sms) {
        await phone.remove(n.id);
        continue;
      }
      messages.add((
        sms: n.message,
        watched: app == null ? n.message.sender : watchedApp(app),
        done: () => phone.remove(n.id),
      ));
    }
    return messages;
  }
}

final bankMessagesProvider = Provider(BankMessages.new);
