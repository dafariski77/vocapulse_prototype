// VocaPulse Design System Tokens ("Calm Clinical Telemetry")
// Exported directly from FigCraft (design/vocapulse_ui.figcraft)

import 'package:material_ui/material_ui.dart';

/// VocaPulse Tokens · Light (Daytime / Office)
abstract final class VocaPulseTokens {
  static const Color surfaceCanvas = Color(0xFFF5F5F7);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color inkPrimary = Color(0xFF1C1C1E);
  static const Color inkSecondary = Color(0xFF52525B);
  static const Color accentAcoustic = Color(0xFF0066CC);
  static const Color statusOptimal = Color(0xFF1E7E34);
  static const Color statusStrain = Color(0xFFB45309);
  static const Color statusCritical = Color(0xFFC9342B);
  static const Color borderHairline = Color(0x141C1C1E); // rgba(28,28,30,0.08)
  static const Color glassChrome = Color(0xC7FFFFFF); // rgba(255,255,255,0.78)
}

/// VocaPulse Tokens · Dark (Evening / Cabin)
abstract final class VocaPulseTokensDark {
  static const Color surfaceCanvas = Color(0xFF121214);
  static const Color surfaceCard = Color(0xFF1C1C1E);
  static const Color inkPrimary = Color(0xFFF5F5F7);
  static const Color inkSecondary = Color(0xFFA1A1AA);
  static const Color accentAcoustic = Color(0xFF3898FF);
  static const Color statusOptimal = Color(0xFF34C759);
  static const Color statusStrain = Color(0xFFF59E0B);
  static const Color statusCritical = Color(0xFFFF5A52);
  static const Color borderHairline = Color(0x1AFFFFFF); // rgba(255,255,255,0.10)
  static const Color glassChrome = Color(0xC71C1C1E); // rgba(28,28,30,0.78)
}

/// VocaPulse Tokens · Bedside OLED (True #000000 Night Sleep)
abstract final class VocaPulseTokensBedsideOLED {
  static const Color surfaceCanvas = Color(0xFF000000);
  static const Color surfaceCard = Color(0xFF0A0A0C);
  static const Color inkPrimary = Color(0xFF636366);
  static const Color inkSecondary = Color(0xFF48484A);
  static const Color inkMuted = Color(0xFF3A3A3C);
  static const Color accentAcoustic = Color(0xFF1D4ED8);
  static const Color statusOptimal = Color(0xFF1E7E34);
  static const Color statusStrain = Color(0xFFB45309);
  static const Color statusCritical = Color(0xFF991B1B);
  static const Color borderHairline = Color(0x0FFFFFFF); // rgba(255,255,255,0.06)
}

/// Concentric radii & spatial constants (R_inner = R_outer - Padding)
abstract final class VocaPulseLayout {
  static const double cardRadius = 24.0;
  static const double cardPadding = 16.0;
  static const double innerRadius = 8.0; // 24 - 16 = 8pt concentric
  static const double minTouchTarget = 48.0;
  static const double screenMargin = 16.0;
}

/// Typography helpers enforcing tabular numerals (tnum) on live metrics.
abstract final class VocaPulseText {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle heroMetric(Color color) => TextStyle(
        fontSize: 42,
        height: 46 / 42,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: color,
        fontFeatures: tabular,
      );

  static TextStyle teleprompter(Color color) => TextStyle(
        fontSize: 22,
        height: 32 / 22,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle screenTitle(Color color) => TextStyle(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle cardHeader(Color color) => TextStyle(
        fontSize: 16,
        height: 21 / 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle telemetryLabel(Color color) => TextStyle(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: color,
        fontFeatures: tabular,
      );
}
