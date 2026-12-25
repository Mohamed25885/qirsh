import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// An UPPERCASE caption over a field (a text field, or a tappable picker); a
/// [sentenceCase] one has a small muted 12 caption in the words as written,
/// 8 above the field and 16 below it, for forms whose fields sit in groups
/// under their own SectionCaption (the Account forms). A form field shows its own validator error in amber; for a picker that
/// has none, pass [errorText] and it is shown under the field in amber.
class CaptionedField extends StatelessWidget {
  const CaptionedField({
    super.key,
    required this.caption,
    required this.child,
    this.errorText,
    this.sentenceCase = false,
  });

  final String caption;
  final Widget child;
  final String? errorText;
  final bool sentenceCase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sentenceCase)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(
              caption,
              style: theme.textTheme.bodySmall!.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          SectionCaption(caption),
        child,
        if (errorText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                errorText!,
                style: Theme.of(context).inputDecorationTheme.errorStyle,
              ),
            ),
          ),
      ],
    );
    return sentenceCase
        ? Padding(padding: const EdgeInsets.only(bottom: 16), child: column)
        : column;
  }
}
