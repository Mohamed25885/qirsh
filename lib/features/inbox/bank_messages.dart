import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/device_preferences.dart';
import '../../core/sms.dart';
import '../../data/providers.dart';
import '../../domain/default_title.dart';
import 'inbox_providers.dart';

/// Whether bank SMS are read (off by default). A Device preference (ADR 0011):
/// the permission is this phone's too.
final bankSmsProvider = boolPreference('bankSms', false);

/// The senders whose messages are read; none means every message passes the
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

/// Reads the bank SMS that came since it last did, each time Qirsh opens.
/// They wait in the phone's own SMS store, so Qirsh never keeps one (ADR 0058).
class BankMessages {
  BankMessages(this._ref);

  final Ref _ref;
  static const _readUntil = 'bankSmsReadUntil';

  /// The same text from the same sender this close together is one message.
  static const _sameMessage = Duration(minutes: 2);

  Future<void>? _running;

  /// Asks for the permission and reads what comes from now on. False when the
  /// user said no.
  Future<bool> turnOn() async {
    if (!await _ref.read(smsInboxProvider).ask()) return false;
    await _setReadUntil(_ref.read(clockProvider)());
    await _ref.read(bankSmsProvider.notifier).set(true);
    return true;
  }

  Future<void> _setReadUntil(DateTime at) async => (await SharedPreferences
          .getInstance())
      .setInt(_readUntil, at.millisecondsSinceEpoch);

  /// Safe to call again while it runs. It never throws.
  Future<void> readNew(Translate tr) =>
      _running ??= _read(tr)
          .catchError(
            // Never the message itself.
            (Object e) => debugPrint('Reading SMS failed: ${e.runtimeType}'),
          )
          .whenComplete(() => _running = null);

  Future<void> _read(Translate tr) async {
    if (!await _ref.read(bankSmsProvider.future)) return;
    final sms = _ref.read(smsInboxProvider);
    if (!await sms.allowed()) {
      // Taken back in Android's settings: off, so that allowing it again
      // later doesn't read what came meanwhile.
      await _ref.read(bankSmsProvider.notifier).set(false);
      return;
    }
    final saved = (await SharedPreferences.getInstance()).getInt(_readUntil);
    if (saved == null) return;
    final readUntil = DateTime.fromMillisecondsSinceEpoch(saved);
    final watched = await _ref.read(watchedSendersProvider.future);
    final importer = _ref.read(textImporterProvider);
    // A little further back, to know a message that was sent twice.
    final messages = await sms.since(readUntil.subtract(_sameMessage));
    for (final (i, m) in messages.indexed) {
      if (!m.at.isAfter(readUntil)) continue;
      final again = messages
          .take(i)
          .any(
            (o) =>
                o.sender == m.sender &&
                o.text == m.text &&
                m.at.difference(o.at) <= _sameMessage,
          );
      if (!again && (watched.isEmpty || watched.contains(m.sender))) {
        final result = await importer.importMessage(
          m.text,
          tr,
          at: m.at,
          sender: m.sender,
        );
        // Not saved: it is still in the phone, for the next time.
        if (result == ImportResult.failed || result == ImportResult.notReady) {
          return;
        }
      }
      await _setReadUntil(m.at);
    }
  }
}

final bankMessagesProvider = Provider(BankMessages.new);
