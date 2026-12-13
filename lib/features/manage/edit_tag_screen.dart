import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/colour_swatch_picker.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/tag_chip.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../entries/entries_screen.dart';
import 'manage_providers.dart';

/// Adds a Tag ([tag] null) or edits one: Name and Colour, no icon, a link to
/// its Entries and a bin that takes it off them (ADR 0018).
class EditTagScreen extends ConsumerStatefulWidget {
  const EditTagScreen({super.key, this.tag});

  final Tag? tag;

  @override
  ConsumerState<EditTagScreen> createState() => _EditTagScreenState();
}

class _EditTagScreenState extends ConsumerState<EditTagScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.tag?.name ?? '',
  );
  late Color _colour = widget.tag?.colourValue ?? defaultTagColour;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(tagsRepositoryProvider);
    final tag = widget.tag;
    final name = _name.text.trim();
    final ok = await saveOrShowError(context, () async {
      if (tag == null) {
        await repo.add(name, colour: _colour.toARGB32());
        return;
      }
      final colourChanged = _colour.toARGB32() != tag.colourValue.toARGB32();
      if (name == tag.name && !colourChanged) return;
      await repo.update(
        tag.id,
        name: name == tag.name ? null : name,
        colour: colourChanged ? _colour.toARGB32() : null,
      );
    });
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete(int entries) async {
    final tag = widget.tag!;
    final sure = await showConfirmSheet(
      context,
      title: context.tr('deleteConfirm', args: [tag.name]),
      message: ref.digits(context.plural('deleteTagNote', entries)),
      confirmLabel: context.tr('delete'),
      cancelLabel: context.tr('cancel'),
    );
    if (!sure || !mounted) return;
    final ok = await saveOrShowError(
      context,
      () => ref.read(tagsRepositoryProvider).delete(tag.id),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tag = widget.tag;
    final entries = tag == null
        ? 0
        : ref.watch(tagEntryCountsProvider).value?[tag.id] ?? 0;
    final muted = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(context.tr(tag == null ? 'addTag' : 'editTag')),
        actions: [
          if (tag != null)
            IconButton(
              key: const Key('deleteTag'),
              tooltip: context.tr('deleteTag'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(entries),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  // The live preview.
                  Center(
                    child: ListenableBuilder(
                      listenable: _name,
                      builder: (_, _) => TagChip(
                        name: _name.text.trim(),
                        colour: _colour,
                        large: true,
                      ),
                    ),
                  ),
                  CaptionedField(
                    caption: context.tr('name'),
                    child: TextFormField(
                      key: const Key('tagName'),
                      controller: _name,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? context.tr('nameRequired')
                          : null,
                    ),
                  ),
                  CaptionedField(
                    caption: context.tr('colour'),
                    child: ColourSwatchPicker(
                      selected: _colour,
                      onChanged: (c) => setState(() => _colour = c),
                    ),
                  ),
                  if (tag != null && entries > 0) ...[
                    const SizedBox(height: 24),
                    InsetGroupedRows(
                      children: [
                        NavRow(
                          key: const Key('seeEntries'),
                          icon: Icons.receipt_long_outlined,
                          title: ref.digits(
                            context.plural('seeEntries', entries),
                          ),
                          onTap: () {
                            ref
                                .read(entriesQueryProvider.notifier)
                                .setFilter(EntryFilter(tagId: tag.id));
                            Navigator.of(context).push(
                              MotionPageRoute<void>(
                                builder: (_) => const EntriesScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                  if (tag != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      ref.digits(context.plural('deleteTagNote', entries)),
                      style: muted.copyWith(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: PillButton(
                key: const Key('saveTag'),
                label: context.tr('save'),
                onPressed: _save,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
