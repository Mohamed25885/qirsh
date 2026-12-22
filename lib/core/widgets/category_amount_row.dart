import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'projected_bar.dart';

/// A Category's icon in a circle of its own soft colour.
class CategoryCircle extends StatelessWidget {
  const CategoryCircle(this.look, {super.key, required this.radius});

  final CategoryStyle look;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: look.colour.withValues(alpha: 0.18),
    foregroundColor: look.colour,
    child: Icon(look.icon, size: radius),
  );
}

/// What was spent on a Category, with a bar under it (canvas Reports and
/// PastTrip).
class CategoryAmountRow extends StatelessWidget {
  const CategoryAmountRow({
    super.key,
    required this.look,
    required this.name,
    this.percent,
    required this.amount,
    required this.part,
    this.limit,
  });

  final CategoryStyle look;
  final String name;
  final String? percent;
  final String amount;

  /// The bar, 0 to 1 and over: against the Limit, else the largest Category.
  final double part;
  final ({String text, bool over})? limit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium!.copyWith(fontSize: 14);
    final muted = theme.colorScheme.onSurfaceVariant;
    final over = limit?.over ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          CategoryCircle(look, radius: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text.rich(
                        TextSpan(
                          text: name,
                          children: [
                            if (percent != null)
                              TextSpan(
                                text: ' · $percent',
                                style: TextStyle(color: muted),
                              ),
                          ],
                        ),
                        style: style,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        amount,
                        textAlign: TextAlign.end,
                        style: style,
                      ),
                    ),
                  ],
                ),
                ProjectedBar(
                  confirmed: part,
                  projected: 0,
                  height: 4,
                  color: over ? theme.colorScheme.error : null,
                ),
                if (limit case final limit?)
                  Text(
                    limit.text,
                    style: theme.textTheme.labelSmall!.copyWith(
                      fontSize: 11,
                      color: over ? theme.colorScheme.error : muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
