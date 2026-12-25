import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/radio_option.dart';
import '../../core/widgets/widgets.dart';
import 'sync_screen.dart';

/// Sync with another phone, from Security and backup (canvas SyncStart, ADR
/// 0064): show a code on this phone, and which way it goes, or scan one.
class SyncStartScreen extends StatefulWidget {
  const SyncStartScreen({super.key});

  @override
  State<SyncStartScreen> createState() => _SyncStartScreenState();
}

class _SyncStartScreenState extends State<SyncStartScreen> {
  bool _oneWay = false;

  Future<void> _open({required bool scans}) async {
    final over = await Navigator.of(context).push<bool>(
      MotionPageRoute(
        builder: (_) => SyncScreen(scans: scans, oneWay: _oneWay),
      ),
    );
    if (over == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(context.tr('syncRow')),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 22),
                    child: Text(
                      context.tr('syncIntro'),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  SectionCaption(context.tr('syncShowCaption')),
                  RadioOption(
                    title: context.tr('syncBoth'),
                    subtitle: context.tr('syncBothSub'),
                    selected: !_oneWay,
                    onTap: () => setState(() => _oneWay = false),
                  ),
                  const SizedBox(height: 10),
                  RadioOption(
                    title: context.tr('syncOther'),
                    subtitle: context.tr('syncOtherSub'),
                    selected: _oneWay,
                    onTap: () => setState(() => _oneWay = true),
                  ),
                  const SizedBox(height: 20),
                  InfoBanner(
                    icon: Icons.smartphone_outlined,
                    text: context.tr('syncOwnNote'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                PillButton(
                  icon: Icons.qr_code,
                  label: context.tr('syncShow'),
                  onPressed: () => _open(scans: false),
                ),
                PillButton(
                  kind: PillKind.outlined,
                  icon: Icons.qr_code_scanner,
                  label: context.tr('syncScan'),
                  onPressed: () => _open(scans: true),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
