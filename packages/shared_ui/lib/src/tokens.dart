import 'package:flutter/material.dart';

/// RideSeat — Glacier Signal color system.
/// Volcanic Dark + Glacier Mist + Ice Blue + Signal Tangerine.
class RsColors {
  RsColors._();

  // Brand & Surfaces
  static const Color volcanic = Color(0xFF172F36);
  static const Color volcanicSurface = Color(0xFF1D353B);
  static const Color signalOrange = Color(0xFFFF896F);
  static const Color signalOrangeSoft = Color(0xFFFCE0D2);
  static const Color glacierMist = Color(0xFFF8F1E9);
  static const Color iceBlue = Color(0xFFA9D8D5);
  static const Color iceBlueSoft = Color(0xFFE4F3F0);

  // Semantic Tokens
  static const Color success = Color(0xFF438B72);
  static const Color successSoft = Color(0xFFE5F2EC);
  static const Color warning = Color(0xFFD9A441);
  static const Color warningSoft = Color(0xFFFBF3E4);
  static const Color error = Color(0xFFC96B58);
  static const Color errorSoft = Color(0xFFFBEAEA);

  // Neutral Surfaces & Typography
  static const Color canvas = glacierMist;
  static const Color surface = Color(0xFFFFFCF8);
  static const Color surfaceAlt = Color(0xFFF5E9DC);
  static const Color border = Color(0xFFE6DDD4);

  static const Color ink = Color(0xFF172F36);
  static const Color inkMuted = Color(0xFF718087);
  static const Color inkSubtle = Color(0xFF8FA0A3);

  // Backward-compatible semantic aliases mapped to Glacier Signal
  static const Color navy900 = volcanic;
  static const Color navy800 = volcanicSurface;
  static const Color primary = signalOrange;
  static const Color primaryMuted = iceBlue;
  static const Color primarySoft = iceBlueSoft;
  static const Color primaryTint = Color(0xFFD2E8E9);
  static const Color sky = iceBlue;

  static const Color emerald = success;
  static const Color emeraldSoft = successSoft;
  static const Color amber = warning;
  static const Color amberSoft = warningSoft;
  static const Color crimson = error;
  static const Color crimsonSoft = errorSoft;
}

class RsSpacing {
  RsSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class RsRadii {
  RsRadii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
  static const double pill = 999;
}
