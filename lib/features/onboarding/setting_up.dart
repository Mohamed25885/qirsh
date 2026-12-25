import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a new phone is getting everything from the other one. The settings
/// come with the data, but Onboarding still has a step or two to go (#169).
final settingUpProvider = NotifierProvider<SettingUp, bool>(SettingUp.new);

class SettingUp extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}
