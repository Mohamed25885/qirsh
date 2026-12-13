import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/save_or_show_error.dart';
import '../../core/theme.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/colour_swatch_picker.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import 'delete_category_sheet.dart';
import 'manage_providers.dart';

/// Adds a Category ([category] null) or edits one, a built-in one included:
/// a live preview, Name, Colour and Icon, and a bin to delete it (ADR 0018).
class EditCategoryScreen extends ConsumerStatefulWidget {
  const EditCategoryScreen({super.key, this.category});

  final Category? category;

  @override
  ConsumerState<EditCategoryScreen> createState() => _EditCategoryScreenState();
}

class _EditCategoryScreenState extends ConsumerState<EditCategoryScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late Color _colour;
  late String _icon;

  Category? get _existing => widget.category;

  @override
  void initState() {
    super.initState();
    final c = _existing;
    // A built-in Category shows its translated name until it is renamed.
    _name = TextEditingController(
      text: c == null ? '' : categoryLabelWith(tr, c),
    );
    _colour = categoryColourOf(c?.builtIn, c?.colour);
    _icon = categoryIconKeyOf(c?.builtIn, c?.icon);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(categoriesRepositoryProvider);
    final existing = _existing;
    final name = _name.text.trim();
    final ok = await saveOrShowError(context, () async {
      if (existing == null) {
        await repo.add(name, colour: _colour.toARGB32(), icon: _icon);
        return;
      }
      // Only what changed is written, so an untouched built-in Category keeps
      // its translated name and its stamp.
      final shownName = categoryLabelWith(tr, existing);
      final colourChanged =
          _colour.toARGB32() !=
          categoryColourOf(existing.builtIn, existing.colour).toARGB32();
      final iconChanged =
          _icon != categoryIconKeyOf(existing.builtIn, existing.icon);
      if (name == shownName && !colourChanged && !iconChanged) return;
      await repo.update(
        existing.id,
        name: name == shownName ? null : name,
        colour: colourChanged ? _colour.toARGB32() : null,
        icon: iconChanged ? _icon : null,
      );
    });
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final c = _existing!;
    final categories = ref.read(categoriesProvider).value ?? [];
    final counts = ref.read(categoryEntryCountsProvider).value ?? {};
    final moveTo = await showDeleteCategorySheet(
      context,
      ref,
      category: c,
      others: [
        for (final o in categories)
          if (o.id != c.id) o,
      ],
      counts: counts,
      entries: counts[c.id] ?? 0,
    );
    if (moveTo == null || !mounted) return;
    final ok = await saveOrShowError(
      context,
      () => ref.read(categoriesRepositoryProvider).delete(c.id, moveTo: moveTo),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? [];
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(
          context.tr(_existing == null ? 'addCategory' : 'editCategory'),
        ),
        actions: [
          // The last Category can't go: Entries need somewhere to move to.
          if (_existing != null)
            IconButton(
              key: const Key('deleteCategory'),
              tooltip: context.tr(
                categories.length > 1 ? 'deleteCategory' : 'lastCategoryNote',
              ),
              icon: const Icon(Icons.delete_outline),
              onPressed: categories.length > 1 ? _delete : null,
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
                  Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: _colour.withValues(alpha: 0.18),
                        foregroundColor: _colour,
                        child: Icon(categoryIcons[_icon], size: 36),
                      ),
                      const SizedBox(height: 10),
                      ListenableBuilder(
                        listenable: _name,
                        builder: (_, _) => Text(
                          _name.text.trim(),
                          textAlign: TextAlign.center,
                          style: text.titleMedium!.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  CaptionedField(
                    caption: context.tr('name'),
                    child: TextFormField(
                      key: const Key('categoryName'),
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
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
                  CaptionedField(
                    caption: context.tr('icon'),
                    child: IconPicker(
                      selected: _icon,
                      colour: _colour,
                      onChanged: (k) => setState(() => _icon = k),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: PillButton(
                key: const Key('saveCategory'),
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
