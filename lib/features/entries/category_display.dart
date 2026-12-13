import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/coverage.dart';
import '../../domain/default_title.dart';
import '../../domain/entry_item.dart';

/// A Category's name: the translation of a built-in one, or the name the
/// user gave (ADR 0018). Never assumes a built-in key.
String categoryLabel(BuildContext context, Category c) =>
    categoryLabelWith(context.tr, c);

/// [categoryLabel] for code with no [BuildContext]: [tr] is the language.
String categoryLabelWith(Translate tr, Category c) =>
    c.name ?? (c.builtIn != null ? tr('categoryName.${c.builtIn}') : '');

/// How a Category looks: the user's colour and icon, else its default.
extension CategoryLook on Category {
  CategoryStyle get look => categoryStyleOf(builtIn, colour, icon);
}

/// A Tag's colour: the user's, else the default blue.
extension TagLook on Tag {
  Color get colourValue => colour == null ? defaultTagColour : Color(colour!);
}

/// The small line under an Entry's Title: its Category, then its Tags, as
/// "Food · Birthday, Trip". Null when it has neither.
String? entrySubtitle(
  BuildContext context,
  EntryItem e,
  List<Category> categories,
  List<Tag> tags,
) {
  final category = categoryById(categories, e.categoryId);
  final names = [
    for (final t in tags)
      if (e.tagIds.contains(t.id)) t.name,
  ];
  final parts = [
    if (category != null) categoryLabel(context, category),
    if (names.isNotEmpty) names.join(', '),
  ];
  return parts.isEmpty ? null : parts.join(' \u00b7 ');
}

/// The Category with [id] among [categories], or null.
Category? categoryById(List<Category> categories, String? id) =>
    categories.where((c) => c.id == id).firstOrNull;

/// The unit a new Coverage starts in: Lodging counts Nights, everything else
/// Days, and no Category yet means Days (ADR 0020).
extension CategoryCoverageUnit on Category? {
  CoverageUnit get defaultCoverageUnit =>
      CoverageUnit.defaultFor(lodging: this?.builtIn == 'lodging');
}

CategoryChoice categoryChoice(BuildContext context, Category c) =>
    CategoryChoice(
      id: c.id,
      builtIn: c.builtIn,
      label: categoryLabel(context, c),
      style: c.look,
    );

/// Asks for one name in a dialog, and returns it (trimmed), or null when
/// cancelled or left empty.
Future<String?> askName(BuildContext context, String title) =>
    showMotionDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title),
    );

/// Asks for a name and adds a Category with it. Returns its id, or null.
Future<String?> addCategoryDialog(BuildContext context, WidgetRef ref) async {
  final name = await askName(context, context.tr('newCategory'));
  if (name == null) return null;
  return ref.read(categoriesRepositoryProvider).add(name);
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title});

  final String title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _text = TextEditingController();
  bool _empty = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _ok() {
    final name = _text.text.trim();
    if (name.isEmpty) {
      setState(() => _empty = true);
    } else {
      Navigator.of(context).pop(name);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const Key('nameField'),
      controller: _text,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: context.tr('name'),
        errorText: _empty ? context.tr('nameRequired') : null,
      ),
      onSubmitted: (_) => _ok(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.tr('cancel')),
      ),
      TextButton(onPressed: _ok, child: Text(context.tr('ok'))),
    ],
  );
}
