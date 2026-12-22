import 'dart:ui';

/// QALUNA / TPQ Design Tokens (deep green actions, one colour per jilid).
abstract final class TPQTokens {
  static const Color brandEmeraldDeep = Color(0xFF0B4A37);
  static const Color brandEmeraldMid = Color(0xFF0B4A37);
  static const Color brandEmeraldDark = Color(0xFF073B2C);
  static const Color brandGoldFab = Color(0xFFE9B949);
  static const Color brandGreenCta = Color(0xFF0B4A37);
  static const Color brandGreenText = Color(0xFF0B4A37);
  static const Color brandInfoBlue = Color(0xFF1D5FB8);
  static const Color brandAmberText = Color(0xFF7A5200);
  static const Color brandCoral = Color(0xFFA3123A);
  static const Color brandCoralText = Color(0xFFA3123A);
  static const Color surfaceCanvas = Color(0xFFEEF2F0);
  static const Color surfaceScreen = Color(0xFFFFFFFF);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceOnHeaderPill = Color(0xFFEEF2F0);
  static const Color surfaceSoftEmerald = Color(0xFFE4EEE9);
  static const Color surfaceSoftBlue = Color(0xFFE8EFF8);
  static const Color surfaceSoftGold = Color(0xFFFFF6DF);
  static const Color surfaceSoftCoral = Color(0xFFFBE9EE);
  static const Color surfaceSoftGray = Color(0xFFEEF2F0);
  static const Color surfaceInput = Color(0xFFFFFFFF);
  static const Color borderCard = Color(0xFFD5DCD8);
  /// Outline of anything tappable or editable: 3:1 against white.
  static const Color borderControl = Color(0xFF7B8982);
  static const Color textDark = Color(0xFF16211C);
  static const Color textMuted = Color(0xFF4F5E57);
  static const Color textOnHeaderSub = Color(0xFFBFE0D2);

  static const double radiusPhone = 34;
  static const double radiusCard = 12;
  static const double radiusButton = 12;
  static const double radiusPill = 10;
  static const double radiusChip = 8;

  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double minTouchTarget = 48;
}
