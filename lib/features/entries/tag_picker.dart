import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import 'category_display.dart';
import 'entries_providers.dart';

/// A bottom sheet to pick any number of Tags, and add new ones. It pops the
/// chosen Tag ids when Done is pressed; closing it any other way changes
/// nothing.
class TagPicker extends ConsumerStatefulWidget {
  const TagPicker({super.key, required this.selected});

  final Set<String> selected;

  @override
  ConsumerState<TagPicker> createState() => _TagPickerState();
}

class _TagPickerState extends ConsumerState<TagPicker> {
  late final Set<String> _picked = {...widget.selected};

  Future<void> _add() async {
    final name = await askName(context, context.tr('newTag'));
    if (name == null) return;
    final id = await ref.read(tagsRepositoryProvider).add(name);
    if (mounted) setState(() => _picked.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final tags = ref.watch(tagsProvider).value ?? [];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final t in tags)
            CheckboxListTile(
              value: _picked.contains(t.id),
              title: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TagChip(name: t.name, colour: t.colourValue),
              ),
              onChanged: (on) => setState(
                () => on! ? _picked.add(t.id) : _picked.remove(t.id),
              ),
            ),
          NavRow(
            icon: Icons.add,
            title: context.tr('newTag'),
            chevron: false,
            onTap: _add,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PillButton(
              label: context.tr('done'),
              onPressed: () => Navigator.of(context).pop(_picked),
            ),
          ),
        ],
      ),
    );
  }
}

/// The names of [ids], in the order of the Tags list, joined for a row's
/// subtitle; "No Tags" when there are none.
String tagNames(BuildContext context, List<Tag> all, Set<String> ids) {
  final names = [
    for (final t in all)
      if (ids.contains(t.id)) t.name,
  ];
  return names.isEmpty ? context.tr('noTags') : names.join(', ');
}
