import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/data/tables.dart';

/// Every colour a ColorScheme holds, by name.
Map<String, Color> _colours(ColorScheme scheme) {
  final builder = DiagnosticPropertiesBuilder();
  scheme.debugFillProperties(builder);
  return {
    for (final p in builder.properties.whereType<ColorProperty>())
      if (p.value != null) p.name!: p.value!,
  };
}

/// Red or pink: a saturated colour with a hue near 0°.
bool _isRedOrPink(Color c) {
  final hsv = HSVColor.fromColor(c);
  return hsv.saturation > 0.25 &&
      hsv.value > 0.2 &&
      (hsv.hue < 20 || hsv.hue > 300);
}

/// WCAG contrast ratio of two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  final dark = qirshTheme(Brightness.dark);
  final light = qirshTheme(Brightness.light);

  test('the dark theme uses the navy ramp from theme.md', () {
    final s = dark.colorScheme;
    expect(s.brightness, Brightness.dark);
    expect(s.primary, const Color(0xFF86A0FA)); // light-blue
    expect(s.surface, const Color(0xFF010C26)); // navy-10
    expect(s.surfaceContainerLowest, const Color(0xFF010717)); // navy-11
    expect(s.surfaceContainerLow, const Color(0xFF021239)); // navy-09
    expect(s.surfaceContainer, const Color(0xFF02174B)); // navy-08
    expect(s.surfaceContainerHigh, const Color(0xFF031D5E)); // navy-07
    expect(s.error, const Color(0xFFE0A23B)); // amber
    expect(s.onSurface, const Color(0xFFF5F5F5));
    expect(s.onSurfaceVariant, const Color(0xFF7B8085));
    expect(dark.scaffoldBackgroundColor, s.surface);
  });

  test('the light theme uses navy-06 as primary on light surfaces', () {
    final s = light.colorScheme;
    expect(s.brightness, Brightness.light);
    expect(s.primary, const Color(0xFF032371)); // navy-06
    expect(s.surface, const Color(0xFFFDFDFD));
    expect(s.error, const Color(0xFF8F5F00)); // amber-dark
    expect(s.surfaceContainerLow, const Color(0xFFF5F5F5));
    expect(s.surfaceContainer, const Color(0xFFF0F1F5));
    expect(s.surfaceContainerHigh, const Color(0xFFE9EBF2));
    expect(s.onSurface, const Color(0xFF0A0A0A));
    expect(s.onSurfaceVariant, const Color(0xFF666666));
  });

  test('errors are amber (darker on light) and good news is green', () {
    expect(dark.colorScheme.error, const Color(0xFFE0A23B));
    expect(light.colorScheme.error, const Color(0xFF8F5F00));
    for (final theme in [dark, light]) {
      expect(theme.colorScheme.tertiary, const Color(0xFF1E9E1E));
    }
  });

  test('error text meets WCAG AA (4.5:1) on every surface, in both themes', () {
    for (final theme in [dark, light]) {
      final s = theme.colorScheme;
      for (final surface in [
        s.surface,
        s.surfaceContainerLow,
        s.surfaceContainer,
      ]) {
        expect(_contrast(s.error, surface), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('no red or pink appears anywhere in either ColorScheme', () {
    for (final theme in [dark, light]) {
      final colours = _colours(theme.colorScheme);
      expect(colours, isNotEmpty);
      for (final MapEntry(key: name, value: c) in colours.entries) {
        expect(_isRedOrPink(c), isFalse, reason: '$name is $c');
      }
    }
  });

  test('every built-in Category has a soft, non-red colour and an icon', () {
    for (final key in builtInCategories) {
      final style = categoryStyles[key];
      expect(style, isNotNull, reason: key);
      expect(_isRedOrPink(style!.colour), isFalse, reason: key);
    }
  });

  test('segmented controls are semi-bold (w600)', () {
    for (final theme in [dark, light]) {
      final style = theme.segmentedButtonTheme.style!.textStyle!.resolve({});
      expect(style!.fontWeight, FontWeight.w600);
    }
  });

  test('buttons, segments and app bar titles keep IBM Plex Sans', () {
    // A theme text style without a family replaces the inherited one, and
    // the button would fall back to the platform font.
    for (final theme in [dark, light]) {
      final styles = {
        'filled': theme.filledButtonTheme.style!.textStyle!.resolve({}),
        'outlined': theme.outlinedButtonTheme.style!.textStyle!.resolve({}),
        'text': theme.textButtonTheme.style!.textStyle!.resolve({}),
        'segmented': theme.segmentedButtonTheme.style!.textStyle!.resolve({}),
        'appBar': theme.appBarTheme.titleTextStyle,
      };
      for (final MapEntry(key: name, value: style) in styles.entries) {
        expect(style!.fontFamily, 'IBM Plex Sans', reason: name);
        expect(style.fontFamilyFallback, [
          'IBM Plex Sans Arabic',
        ], reason: name);
      }
    }
  });

  test('green money text meets WCAG AA on the surfaces, in both themes', () {
    for (final theme in [dark, light]) {
      final s = theme.colorScheme;
      for (final surface in [s.surface, s.surfaceContainerLow]) {
        expect(_contrast(goodNewsText(s), surface), greaterThanOrEqualTo(4.5));
      }
    }
    expect(goodNewsText(light.colorScheme), const Color(0xFF177A17));
  });

  test('text is IBM Plex Sans, falling back to IBM Plex Sans Arabic', () {
    for (final theme in [dark, light]) {
      final body = theme.textTheme.bodyMedium!;
      expect(body.fontFamily, 'IBM Plex Sans');
      expect(body.fontFamilyFallback, ['IBM Plex Sans Arabic']);
    }
  });

  test('a selected segment is secondaryContainer (navy-07 on dark)', () {
    final bg = dark.segmentedButtonTheme.style!.backgroundColor!.resolve({
      WidgetState.selected,
    });
    expect(bg, const Color(0xFF031D5E));
  });

  test('a switch that is off does not look on', () {
    for (final theme in [dark, light]) {
      final s = theme.colorScheme;
      final track = theme.switchTheme.trackColor!.resolve({});
      // Off: an empty (transparent) track, never the primary fill.
      expect(track, isNot(s.primary));
      expect(track, isNot(s.primaryContainer));
      expect(theme.switchTheme.thumbColor!.resolve({}), s.onSurfaceVariant);
      expect(
        theme.switchTheme.trackOutlineColor!.resolve({}),
        s.onSurfaceVariant,
      );
    }
  });

  test('the off switch meets 3:1 non-text contrast on the surfaces', () {
    for (final theme in [dark, light]) {
      final s = theme.colorScheme;
      final outline = theme.switchTheme.trackOutlineColor!.resolve({})!;
      final thumb = theme.switchTheme.thumbColor!.resolve({})!;
      for (final surface in [
        s.surface,
        s.surfaceContainerLow,
        s.surfaceContainer,
      ]) {
        expect(_contrast(outline, surface), greaterThanOrEqualTo(3));
        expect(_contrast(thumb, surface), greaterThanOrEqualTo(3));
      }
    }
  });

  test('badges are primary, never amber: amber only means over', () {
    for (final theme in [dark, light]) {
      expect(theme.badgeTheme.backgroundColor, theme.colorScheme.primary);
      expect(theme.badgeTheme.textColor, theme.colorScheme.onPrimary);
    }
  });

  test('snackbars match the CompDialogs board: floating, radius 14', () {
    for (final (theme, bg, fg, action) in [
      (dark, 0xFFF5F5F5, 0xFF010C26, 0xFF032371),
      (light, 0xFF0A0A0A, 0xFFFDFDFD, 0xFF86A0FA),
    ]) {
      final bar = theme.snackBarTheme;
      expect(bar.behavior, SnackBarBehavior.floating);
      expect(
        bar.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );
      expect(bar.backgroundColor, Color(bg));
      expect(bar.contentTextStyle!.color, Color(fg));
      expect(bar.actionTextColor, Color(action));
    }
  });
}
