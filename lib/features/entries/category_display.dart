import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets/dialogs.dart';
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

/// The small line under an Entry's Title: its Category, then the Debit Card as "••1234" if it has one ([card], already
/// formatted), then its Tags: "Food · ••1234 · Birthday, Trip". Null when it has none of them.
String? entrySubtitle(
  BuildContext context,
  EntryItem e,
  List<Category> categories,
  List<Tag> tags, {
  String? card,
}) {
  final category = categoryById(categories, e.categoryId);
  final names = [
    for (final t in tags)
      if (e.tagIds.contains(t.id)) t.name,
  ];
  final parts = [
    // Whose share it was, or who paid it back (ADR 0034).
    if (e.person case final person?)
      context.tr(e.isPayback ? 'fromPerson' : 'forPerson', args: [person.name]),
    if (category != null) categoryLabel(context, category),
    // Before the Tags: the line is cut at the end, and a card is short.
    ?card,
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
    showInputDialog<String>(
      context,
      title: title,
      parse: (t) => t.trim().isEmpty ? null : t.trim(),
      invalidText: context.tr('nameRequired'),
      label: context.tr('name'),
      fieldKey: const Key('nameField'),
    );

/// Asks for a name and adds a Category with it. Returns its id, or null.
Future<String?> addCategoryDialog(BuildContext context, WidgetRef ref) async {
  final name = await askName(context, context.tr('newCategory'));
  if (name == null) return null;
  return ref.read(categoriesRepositoryProvider).add(name);
}
