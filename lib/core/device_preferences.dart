import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'themeMode';
const _remindersKey = 'remindersEnabled';

/// One Device preference kept on this phone in `shared_preferences` under
/// [key] (ADR 0011): [decode] turns what was saved into a value (null for
/// nothing or something unknown, which falls back to [fallback]) and [encode]
/// turns a value into a bool or a String. [set] saves it and updates the app
/// at once.
class PhonePreference<T> extends AsyncNotifier<T> {
  PhonePreference(
    this.key,
    this.fallback, {
    required this.decode,
    required this.encode,
  });

  final String key;
  final T fallback;
  final T? Function(Object saved) decode;
  final Object Function(T value) encode;

  @override
  Future<T> build() async {
    final saved = (await SharedPreferences.getInstance()).get(key);
    return saved == null ? fallback : decode(saved) ?? fallback;
  }

  Future<void> set(T value) async {
    final phone = await SharedPreferences.getInstance();
    switch (encode(value)) {
      case final bool b:
        await phone.setBool(key, b);
      case final String text:
        await phone.setString(key, text);
      case final other:
        throw ArgumentError.value(other, 'encode');
    }
    state = AsyncData(value);
  }
}

/// A true/false Device preference under [key], [fallback] until set.
AsyncNotifierProvider<PhonePreference<bool>, bool> boolPreference(
  String key,
  bool fallback,
) => AsyncNotifierProvider(
  () => PhonePreference<bool>(
    key,
    fallback,
    decode: (saved) => saved as bool?,
    encode: (on) => on,
  ),
);

/// The theme the user chose: System (the default), Dark or Light. A Device
/// preference kept on this phone next to the language (ADR 0011); the app
/// follows it at once.
final themeModeProvider =
    AsyncNotifierProvider<PhonePreference<ThemeMode>, ThemeMode>(
      () => PhonePreference(
        _themeKey,
        ThemeMode.system,
        decode: (saved) =>
            ThemeMode.values.where((m) => m.name == saved).firstOrNull,
        encode: (mode) => mode.name,
      ),
    );

/// Whether Reminders are on (the default). A Device preference (ADR 0011);
/// while off, nothing is scheduled (ADR 0024).
final remindersEnabledProvider = boolPreference(_remindersKey, true);

/// When the Inbox is reminded about, and whether it is.
typedef InboxReminder = ({int hour, int minute, bool on});

AsyncNotifierProvider<PhonePreference<InboxReminder>, InboxReminder>
_inboxReminder(String key, int hour) => AsyncNotifierProvider(
  () => PhonePreference(
    key,
    (hour: hour, minute: 0, on: true),
    decode: (saved) {
      final m = RegExp(r'^(\d\d):(\d\d)( off)?$').firstMatch('$saved');
      if (m == null) return null;
      final hour = int.parse(m[1]!), minute = int.parse(m[2]!);
      return hour > 23 || minute > 59
          ? null
          : (hour: hour, minute: minute, on: m[3] == null);
    },
    encode: (r) =>
        '${'${r.hour}'.padLeft(2, '0')}:${'${r.minute}'.padLeft(2, '0')}'
        '${r.on ? '' : ' off'}',
  ),
);

/// The two Inbox Reminders, at 9 pm and 11 am until changed (ADR 0067). Device
/// preferences (ADR 0011); both are silent while Reminders are off.
final inboxEveningProvider = _inboxReminder('inboxEvening', 21);
final inboxMorningProvider = _inboxReminder('inboxMorning', 11);

/// Whether Home shows the card for the next Trip, "Vietnam starts in 3 days"
/// (on by default). A Device preference (ADR 0011).
final upcomingTripCardProvider = boolPreference('upcomingTripCard', true);
