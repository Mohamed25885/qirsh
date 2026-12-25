import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/step_guide.dart';
import '../../data/merge_repository.dart';
import 'sync_screen.dart';
import 'sync_widgets.dart';

/// "I already use Qirsh on another phone" (canvas NewPhoneSteps, ADR 0064):
/// what to do there, then the scan. Pops what arrived, or null when nothing
/// did, whatever the reason.
class NewPhoneScreen extends StatelessWidget {
  const NewPhoneScreen({super.key});

  Future<void> _scan(BuildContext context) async {
    final arrived = await Navigator.of(context).push<MergeResult>(
      MotionPageRoute(builder: (_) => const SyncScreen.newPhone()),
    );
    if (context.mounted) Navigator.of(context).pop(arrived);
  }

  @override
  Widget build(BuildContext context) => SyncPage(
    back: true,
    onClose: () => Navigator.of(context).pop(),
    actions: [
      PillButton(
        icon: Icons.qr_code_scanner,
        label: context.tr('newPhoneScan'),
        onPressed: () => _scan(context),
      ),
    ],
    children: [
      SyncQuestion(title: context.tr('newPhone')),
      for (var i = 1; i <= 3; i++)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
          child: GuideStep(
            number: i,
            title: context.tr('newPhone$i'),
            hint: context.tr('newPhone${i}Sub'),
          ),
        ),
      InfoBanner(icon: Icons.wifi, text: context.tr('sameWifi')),
    ],
  );
}
