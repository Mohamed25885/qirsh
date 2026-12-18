import 'package:material_ui/material_ui.dart';

/// The 88 quiet circle holding an [icon], on top of App Lock's suggestion
/// (the logo itself is QirshMark, ADR 0030).
class CoinMark extends StatelessWidget {
  const CoinMark({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.secondaryContainer,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 44, color: scheme.primary),
      ),
    );
  }
}
