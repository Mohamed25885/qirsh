import 'package:material_ui/material_ui.dart';

/// The 88 quiet circle holding an [icon], on top of App Lock's suggestion
/// (the logo itself is QirshMark, ADR 0029), or of a Sync's message. Amber when
/// it says that something [stopped].
class CoinMark extends StatelessWidget {
  const CoinMark({super.key, required this.icon, this.stopped = false});

  final IconData icon;
  final bool stopped;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: stopped
              ? scheme.errorContainer.withAlpha(0x2E)
              : scheme.secondaryContainer,
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 44,
          color: stopped ? scheme.error : scheme.primary,
        ),
      ),
    );
  }
}
