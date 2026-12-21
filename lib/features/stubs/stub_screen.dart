import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// A minimal destination for a v1 entry point whose screen has not landed
/// yet: its title and "Coming soon". Never a dead tap (issue #91).
class StubScreen extends StatelessWidget {
  const StubScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          context.tr('comingSoon'),
          style: theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
