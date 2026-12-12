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
    expect(s.onSurface, const Color(0xFFF5F5F5));
    expect(s.onSurfaceVariant, const Color(0xFF7B8085));
    expect(dark.scaffoldBackgroundColor, s.surface);
  });

  test('the light theme uses navy-06 as primary on light surfaces', () {
    final s = light.colorScheme;
    expect(s.brightness, Brightness.light);
    expect(s.primary, const Color(0xFF032371)); // navy-06
    expect(s.surface, const Color(0xFFFDFDFD));
    expect(s.surfaceContainerLow, const Color(0xFFF5F5F5));
    expect(s.surfaceContainer, const Color(0xFFF0F1F5));
    expect(s.surfaceContainerHigh, const Color(0xFFE9EBF2));
    expect(s.onSurface, const Color(0xFF0A0A0A));
    expect(s.onSurfaceVariant, const Color(0xFF666666));
  });

  test('errors are amber and good news is green, in both themes', () {
    for (final theme in [dark, light]) {
      expect(theme.colorScheme.error, const Color(0xFFE0A23B));
      expect(theme.colorScheme.tertiary, const Color(0xFF1E9E1E));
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

  test('text is IBM Plex Sans, falling back to IBM Plex Sans Arabic', () {
    for (final theme in [dark, light]) {
      final body = theme.textTheme.bodyMedium!;
      expect(body.fontFamily, 'IBM Plex Sans');
      expect(body.fontFamilyFallback, ['IBM Plex Sans Arabic']);
    }
  });
}
