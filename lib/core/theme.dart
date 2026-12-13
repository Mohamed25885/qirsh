import 'package:material_ui/material_ui.dart';

/// Qirsh's colour tokens, named as in docs/design/theme.md. No red and no
/// pink anywhere: amber stands in for warnings and errors.
abstract final class QirshColours {
  static const navy01 = Color(0xFFCDD3E3);
  static const navy02 = Color(0xFFABB6D0);
  static const navy03 = Color(0xFF8191B8);
  static const navy04 = Color(0xFF576CA0);
  static const navy05 = Color(0xFF2D4889);
  static const navy06 = Color(0xFF032371);
  static const navy07 = Color(0xFF031D5E);
  static const navy08 = Color(0xFF02174B);
  static const navy09 = Color(0xFF021239);
  static const navy10 = Color(0xFF010C26);
  static const navy11 = Color(0xFF010717);

  /// Charts, progress bars and primary accents on dark.
  static const lightBlue = Color(0xFF86A0FA);

  /// Good news only: Income, Refunds, saved, under budget, on track.
  static const green = Color(0xFF1E9E1E);
  static const greenTint = Color(0xFFD2ECD2);

  /// Green text on light surfaces: #1E9E1E is only about 3.3:1 there, this
  /// is 5.4:1. Fills keep [green].
  static const greenDark = Color(0xFF177A17);

  /// Over a limit or budget, and form errors.
  static const amber = Color(0xFFE0A23B);

  /// Amber for error text on light surfaces: #E0A23B is only 2:1 there, this
  /// is 5.4:1 (WCAG AA needs 4.5:1).
  static const amberDark = Color(0xFF8F5F00);

  static const textOnDark = Color(0xFFF5F5F5);
  static const textOnLight = Color(0xFF0A0A0A);
  static const mutedOnDark = Color(0xFF7B8085);
  static const mutedOnLight = Color(0xFF666666);
}

/// A built-in Category's round icon: its symbol and its soft colour.
typedef CategoryStyle = ({IconData icon, Color colour});

/// The fixed look of each built-in Category, by its key in
/// `builtInCategories`. Blues, teals, greens and ambers only.
const categoryStyles = <String, CategoryStyle>{
  'food': (icon: Icons.restaurant_outlined, colour: Color(0xFFE0A23B)),
  'groceries': (
    icon: Icons.shopping_basket_outlined,
    colour: Color(0xFF3FA66B),
  ),
  'transport': (icon: Icons.directions_bus_outlined, colour: Color(0xFF2F80ED)),
  'lodging': (icon: Icons.bed_outlined, colour: Color(0xFF1C9C8C)),
  'shopping': (icon: Icons.shopping_bag_outlined, colour: Color(0xFF4DB6AC)),
  'bills_utilities': (
    icon: Icons.receipt_long_outlined,
    colour: Color(0xFF5B8DEF),
  ),
  'health': (icon: Icons.healing_outlined, colour: Color(0xFF26C6DA)),
  'entertainment': (icon: Icons.movie_outlined, colour: Color(0xFF9CCC65)),
  'travel_activities': (icon: Icons.hiking_outlined, colour: Color(0xFF00897B)),
  'fees': (icon: Icons.request_quote_outlined, colour: Color(0xFF78909C)),
  'gifts': (icon: Icons.card_giftcard_outlined, colour: Color(0xFFFFB74D)),
  'other': (icon: Icons.more_horiz, colour: Color(0xFF90A4AE)),
};

/// A Category the user added: no built-in key, so one look for all of them
/// (ADR 0018).
const customCategoryStyle = (
  icon: Icons.label_outline,
  colour: Color(0xFF5B8DEF),
);

/// The colour of good-news text (Income, Refunds, saved): green, darker on
/// light surfaces so it stays readable.
Color goodNewsText(ColorScheme scheme) => scheme.brightness == Brightness.light
    ? QirshColours.greenDark
    : QirshColours.green;

/// The app theme for [brightness]. Dark is designed first; the ColorScheme
/// roles are mapped in docs/design/theme.md.
ThemeData qirshTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  // Every role is set by hand, never generated from a seed, so no red can
  // slip in through a generated error or tertiary colour.
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? QirshColours.lightBlue : QirshColours.navy06,
    onPrimary: dark ? QirshColours.navy10 : Colors.white,
    primaryContainer: dark ? QirshColours.navy06 : QirshColours.navy01,
    onPrimaryContainer: dark ? QirshColours.textOnDark : QirshColours.navy09,
    secondary: dark ? QirshColours.navy03 : QirshColours.navy05,
    onSecondary: dark ? QirshColours.navy10 : Colors.white,
    secondaryContainer: dark ? QirshColours.navy07 : QirshColours.navy01,
    onSecondaryContainer: dark ? QirshColours.textOnDark : QirshColours.navy09,
    tertiary: QirshColours.green,
    onTertiary: Colors.white,
    tertiaryContainer: QirshColours.greenTint,
    onTertiaryContainer: QirshColours.textOnLight,
    error: dark ? QirshColours.amber : QirshColours.amberDark,
    onError: dark ? QirshColours.textOnLight : Colors.white,
    errorContainer: QirshColours.amber,
    onErrorContainer: QirshColours.textOnLight,
    surface: dark ? QirshColours.navy10 : const Color(0xFFFDFDFD),
    onSurface: dark ? QirshColours.textOnDark : QirshColours.textOnLight,
    onSurfaceVariant: dark
        ? QirshColours.mutedOnDark
        : QirshColours.mutedOnLight,
    surfaceContainerLowest: dark ? QirshColours.navy11 : Colors.white,
    surfaceContainerLow: dark ? QirshColours.navy09 : const Color(0xFFF5F5F5),
    surfaceContainer: dark ? QirshColours.navy08 : const Color(0xFFF0F1F5),
    surfaceContainerHigh: dark ? QirshColours.navy07 : const Color(0xFFE9EBF2),
    surfaceContainerHighest: dark ? QirshColours.navy06 : QirshColours.navy01,
    outline: QirshColours.navy02,
    outlineVariant: dark ? QirshColours.navy07 : QirshColours.navy01,
    inverseSurface: dark ? QirshColours.textOnDark : QirshColours.navy09,
    onInverseSurface: dark ? QirshColours.textOnLight : QirshColours.textOnDark,
    inversePrimary: dark ? QirshColours.navy06 : QirshColours.lightBlue,
    // Flat surfaces: elevation doesn't tint them.
    surfaceTint: Colors.transparent,
  );
  // Theme text styles below replace the inherited style rather than merge
  // with it, so each names the family, or it would fall back to the
  // platform font.
  const plex = TextStyle(
    fontFamily: 'IBM Plex Sans',
    fontFamilyFallback: ['IBM Plex Sans Arabic'],
  );
  final semiBold = plex.copyWith(fontWeight: FontWeight.w600);
  final fieldShape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
  );
  final chipLabel = plex.copyWith(fontSize: 14, color: scheme.onSurface);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    // Plex Sans has no Arabic letters, so they come from Plex Sans Arabic.
    fontFamily: plex.fontFamily,
    fontFamilyFallback: plex.fontFamilyFallback,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: plex.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    // Counts (the Inbox badge) are primary: amber only ever means over.
    badgeTheme: BadgeThemeData(
      backgroundColor: scheme.primary,
      textColor: scheme.onPrimary,
      largeSize: 20,
      textStyle: semiBold.copyWith(fontSize: 10),
    ),
    // Outlined in navy-02; a selected chip is filled, with no border.
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? BorderSide(color: scheme.secondaryContainer)
            : BorderSide(color: scheme.outline),
      ),
      backgroundColor: Colors.transparent,
      selectedColor: scheme.secondaryContainer,
      labelStyle: chipLabel,
      secondaryLabelStyle: chipLabel.copyWith(fontWeight: FontWeight.w600),
      iconTheme: IconThemeData(color: scheme.onSurface, size: 18),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: fieldShape,
      enabledBorder: fieldShape.copyWith(
        borderSide: BorderSide(color: scheme.outline),
      ),
      // A form error is amber (the `error` role), 2 thick, 12 text.
      errorBorder: fieldShape.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      focusedErrorBorder: fieldShape.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      errorStyle: plex.copyWith(fontSize: 12, color: scheme.error),
    ),
    // Buttons are full-width pills.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: semiBold.copyWith(fontSize: 16),
      ),
    ),
    // The "ghost" pill: a second action beside the primary one.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        textStyle: semiBold.copyWith(fontSize: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: semiBold.copyWith(fontSize: 14)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll(semiBold.copyWith(fontSize: 14)),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.secondaryContainer
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? scheme.onSurfaceVariant
              : states.contains(WidgetState.selected)
              ? scheme.onSecondaryContainer
              : scheme.onSurface,
        ),
      ),
    ),
    // Off is an outlined, empty track with a muted thumb; on is the primary
    // fill. The Material default off track on dark navy read as on.
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : Colors.transparent,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : scheme.onSurfaceVariant, // 3:1 on the surfaces; outline is 2:1
      ),
    ),
  );
}
