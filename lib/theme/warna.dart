import 'package:flutter/material.dart';

/// Colours of the current brightness. Book cover colours live in `Jilid` and
/// stay the same in light and dark.
@immutable
class Warna extends ThemeExtension<Warna> {
  final Brightness brightness;

  /// Text and strong lines.
  final Color ink;

  /// Secondary text.
  final Color sub;

  /// Hairline between rows.
  final Color line;

  /// Outline of anything tappable or editable.
  final Color ctl;

  /// Page background, and text on [ink] and [brand].
  final Color paper;

  /// Quiet panels.
  final Color wash;
  final Color brand;
  final Color danger;
  final Color gold;

  const Warna._({
    required this.brightness,
    required this.ink,
    required this.sub,
    required this.line,
    required this.ctl,
    required this.paper,
    required this.wash,
    required this.brand,
    required this.danger,
    required this.gold,
  });

  static const terang = Warna._(
    brightness: Brightness.light,
    ink: Color(0xFF16211C),
    sub: Color(0xFF4F5E57),
    line: Color(0xFFD5DCD8),
    ctl: Color(0xFF7B8982),
    paper: Color(0xFFFFFFFF),
    wash: Color(0xFFEEF2F0),
    brand: Color(0xFF0B4A37),
    danger: Color(0xFFA3123A),
    gold: Color(0xFFE9B949),
  );

  static const gelap = Warna._(
    brightness: Brightness.dark,
    ink: Color(0xFFEAF0EC),
    sub: Color(0xFFB4C2BB),
    line: Color(0xFF33413A),
    ctl: Color(0xFF8A9A92),
    paper: Color(0xFF121A16),
    wash: Color(0xFF1D2823),
    brand: Color(0xFF6FD0A4),
    danger: Color(0xFFFF9BB0),
    gold: Color(0xFFE9B949),
  );

  bool get isDark => brightness == Brightness.dark;

  @override
  Warna copyWith() => this;

  // Switching brightness is instant; there is nothing to blend.
  @override
  Warna lerp(Warna? other, double t) => t < 0.5 || other == null ? this : other;
}

extension WarnaContext on BuildContext {
  Warna get w => Theme.of(this).extension<Warna>() ?? Warna.terang;
}
