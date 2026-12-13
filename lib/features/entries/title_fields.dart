import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/captioned_field.dart';

/// The Title (required) and Description (optional, several lines) of an
/// Entry, each under its UPPERCASE caption (ADR 0027). Shared by Add, Edit
/// and the quick-entry confirm screen.
class TitleFields extends StatelessWidget {
  const TitleFields({
    super.key,
    required this.title,
    required this.description,
    this.titleHint,
    this.titleRequired = true,
    this.autofocusTitle = false,
  });

  final TextEditingController title;
  final TextEditingController description;

  /// Shown while the Title is empty, e.g. the kind a blank Title falls back to.
  final String? titleHint;

  /// False where an empty Title is replaced by a default (an Exchange).
  final bool titleRequired;
  final bool autofocusTitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CaptionedField(
        caption: context.tr('title'),
        child: TextFormField(
          key: const Key('title'),
          controller: title,
          autofocus: autofocusTitle,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: titleHint),
          validator: (t) => titleRequired && (t ?? '').trim().isEmpty
              ? context.tr('titleRequired')
              : null,
        ),
      ),
      CaptionedField(
        caption: context.tr('description'),
        child: TextFormField(
          key: const Key('description'),
          controller: description,
          minLines: 2,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: context.tr('descriptionHint')),
        ),
      ),
    ],
  );
}
