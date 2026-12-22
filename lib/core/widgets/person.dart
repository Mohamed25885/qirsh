import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The colour of a Person: always the same one for the same [id], from the
/// Category palette.
Color personColour(String id) =>
    swatchColours[id.codeUnits.fold(0, (sum, c) => (sum * 31 + c) & 0xFFFFFF) %
        swatchColours.length];

/// A Person's initial on a tint of their colour.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.id,
    required this.name,
    this.size = 40,
  });

  final String id;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: personColour(id).withValues(alpha: 0.28),
        shape: BoxShape.circle,
      ),
      child: Text(
        name.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: Theme.of(context).textTheme.bodyMedium!
            .copyWith(fontSize: size * 0.42, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// A Person as a pill, 40 high: filled with a tint of their colour when
/// [selected], outlined when not. [onRemove] adds an x; [percent] says their
/// part of a Partial Split.
class PersonChip extends StatelessWidget {
  const PersonChip({
    super.key,
    required this.id,
    required this.name,
    this.selected = false,
    this.percent,
    this.onTap,
    this.onRemove,
  });

  final String id;
  final String name;
  final bool selected;
  final String? percent;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = personColour(id);
    return Semantics(
      container: true,
      button: onTap != null,
      selected: onTap == null ? null : selected,
      child: Material(
        color: selected ? colour.withValues(alpha: 0.2) : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? colour : theme.colorScheme.outline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 6,
                end: onRemove == null ? 14 : 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PersonAvatar(id: id, name: name, size: 28),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      percent == null ? name : '$name $percent',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: context.tr('removePerson', args: [name]),
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      onPressed: onRemove,
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
