import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A card on a navy gradient that shows what the user is typing: an icon and
/// [title] on top, a [number] line (left to right, even in Arabic) and two
/// footer lines, [startLine] and [endLine]. The Credit Card and Bank Account
/// forms use it so the card builds itself as the form is filled.
class CardPreview extends StatelessWidget {
  const CardPreview({
    super.key,
    required this.icon,
    required this.title,
    required this.number,
    required this.startLine,
    this.endLine,
  });

  final IconData icon;
  final String title;

  /// "•••• •••• •••• 4521" or a balance; always shown left to right.
  final String number;
  final String startLine;
  final String? endLine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const onNavy = Color(0xFFF5F5F5);
    final footer = text.bodySmall!.copyWith(color: QirshColours.navy01);
    Widget ring(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: alpha)),
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 196),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            QirshColours.navy06,
            QirshColours.navy05,
            QirshColours.navy04,
          ],
          stops: [0, 0.6, 1],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(end: -40, top: -60, child: ring(200, 0.13)),
          PositionedDirectional(end: 20, top: -90, child: ring(200, 0.09)),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: onNavy),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium!.copyWith(
                            color: onNavy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(icon, size: 26, color: QirshColours.navy01),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      number,
                      textAlign: TextAlign.start,
                      style: text.titleLarge!.copyWith(
                        color: onNavy,
                        letterSpacing: 2.4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(child: Text(startLine, style: footer)),
                      if (endLine != null) ...[
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            endLine!,
                            textAlign: TextAlign.end,
                            style: footer,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
