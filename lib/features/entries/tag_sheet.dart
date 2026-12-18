import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../data/tables.dart' show swatchColourValues;
import '../../data/tags_repository.dart' show tagNameKey;
import '../manage/manage_providers.dart';
import 'category_display.dart';
import 'entries_providers.dart';

/// The 4 colours offered for a Tag made in the sheet, picked from
/// `swatchColourValues` by place (blue, green, amber, cyan); the first is the
/// default.
final _newTagColours = [
  for (final i in const [_blue, _green, _amber, _cyan]) swatchColourValues[i],
];
const _blue = 9, _green = 2, _amber = 1, _cyan = 7;

/// Opens a [TagSheet] on [selected] and returns the Tag ids chosen when Done
/// is pressed; null when closed any other way, which changes nothing.
Future<Set<String>?> showTagSheet(BuildContext context, Set<String> selected) =>
    showQirshSheet<Set<String>>(
      context,
      builder: (_) => TagSheet(selected: selected),
    );

/// Search at the top; "Create “…”" with 4 colour dots when the text is not yet
/// a Tag; then All Tags, each with its colour dot, Entry count and checkbox.
class TagSheet extends ConsumerStatefulWidget {
  const TagSheet({super.key, required this.selected});

  final Set<String> selected;

  @override
  ConsumerState<TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends ConsumerState<TagSheet> {
  late final Set<String> _picked = {...widget.selected};
  final _search = TextEditingController();
  int _newColour = _newTagColours.first;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create(String name) async {
    final id = await ref
        .read(tagsRepositoryProvider)
        .add(name, colour: _newColour);
    if (!mounted) return;
    setState(() => _picked.add(id));
    _search.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tags = ref.watch(tagsProvider).value ?? [];
    final counts = ref.watch(tagEntryCountsProvider).value ?? {};
    final query = _search.text.trim();
    final key = tagNameKey(query);
    final matches = [
      for (final t in tags)
        if (query.isNotEmpty && tagNameKey(t.name).contains(key)) t,
    ];
    final rest = [
      for (final t in tags)
        if (!matches.contains(t)) t,
    ];
    final canCreate =
        query.isNotEmpty && !tags.any((t) => tagNameKey(t.name) == key);
    Widget row(Tag t) => _TagRow(
      tag: t,
      count: counts[t.id] ?? 0,
      checked: _picked.contains(t.id),
      onChanged: (on) =>
          setState(() => on ? _picked.add(t.id) : _picked.remove(t.id)),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('tags'),
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                context.tr('tagsPicked', args: ['${_picked.length}']),
                style: theme.textTheme.bodySmall!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: TextField(
            key: const Key('tagSearch'),
            controller: _search,
            autofocus: true,
            decoration: InputDecoration(
              hintText: context.tr('searchTags'),
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              if (matches.isNotEmpty || canCreate) ...[
                const SizedBox(height: 12),
                InsetGroupedRows(
                  children: [
                    for (final t in matches) row(t),
                    if (canCreate)
                      _CreateRow(
                        name: query,
                        colour: _newColour,
                        onColour: (c) => setState(() => _newColour = c),
                        onCreate: () => _create(query),
                      ),
                  ],
                ),
              ],
              if (rest.isNotEmpty) ...[
                SectionCaption(context.tr('allTagsHeading')),
                InsetGroupedRows(children: [for (final t in rest) row(t)]),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PillButton(
            label: context.tr('done'),
            onPressed: () => Navigator.of(context).pop(_picked),
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.colour, {this.ring});

  final Color colour;
  final Color? ring;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      color: colour,
      shape: BoxShape.circle,
      boxShadow: ring == null
          ? null
          : [
              BoxShadow(
                color: Theme.of(context).colorScheme.surfaceContainer,
                spreadRadius: 2,
              ),
              BoxShadow(color: ring!, spreadRadius: 3.5),
            ],
    ),
  );
}

class _CreateRow extends StatelessWidget {
  const _CreateRow({
    required this.name,
    required this.colour,
    required this.onColour,
    required this.onCreate,
  });

  final String name;
  final int colour;
  final ValueChanged<int> onColour;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const Key('createTag'),
              onTap: onCreate,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Icon(Icons.add, size: 18, color: scheme.primary),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        context.tr('createTag', args: [name]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final c in _newTagColours)
            Semantics(
              button: true,
              selected: c == colour,
              child: GestureDetector(
                key: Key('newTagColour$c'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onColour(c),
                // A 36 square target round the 14 dot.
                child: SizedBox(
                  width: 36,
                  height: 48,
                  child: Center(
                    child: _Dot(
                      Color(c),
                      ring: c == colour ? scheme.primary : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tag,
    required this.count,
    required this.checked,
    required this.onChanged,
  });

  final Tag tag;
  final int count;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      checked: checked,
      child: InkWell(
        onTap: () => onChanged(!checked),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _Dot(tag.colourValue),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tag.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontWeight: checked ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                Text(
                  '$count',
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: checked ? scheme.primary : null,
                    border: checked
                        ? null
                        : Border.all(color: scheme.outline, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: checked
                      ? Icon(Icons.check, size: 14, color: scheme.onPrimary)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
