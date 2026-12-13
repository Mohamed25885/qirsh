import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// An UPPERCASE caption over a field (a text field, or a tappable picker).
/// A form field shows its own validator error in amber; for a picker that
/// has none, pass [errorText] and it is shown under the field in amber.
class CaptionedField extends StatelessWidget {
  const CaptionedField({
    super.key,
    required this.caption,
    required this.child,
    this.errorText,
  });

  final String caption;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(caption),
        child,
        if (errorText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, top: 8),
            child: Text(
              errorText!,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontSize: 12,
                color: scheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
