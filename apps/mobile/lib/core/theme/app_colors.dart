import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary palette
  static const Color primary = Color(0xFF14243A);
  static const Color secondary = Color(0xFF203B5C);
  static const Color accent = Color(0xFF12A89D);

  // Screen convenience aliases
  static const Color navyPrimary = Color(0xFF14243A);
  static const Color navySecondary = Color(0xFF203B5C);
  static const Color tealAccent = Color(0xFF12A89D);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF5F7FA);

  // Backgrounds
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFECEFF4);

  // Text
  static const Color textPrimary = Color(0xFF172333);
  static const Color textSecondary = Color(0xFF728096);
  static const Color textDisabled = Color(0xFFADB8C9);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Semantic
  static const Color warning = Color(0xFFE9A23B);
  static const Color error = Color(0xFFD9534F);
  static const Color success = Color(0xFF269B71);
  static const Color info = Color(0xFF3D8EE8);

  // Crowd levels
  static const Color crowdLow = Color(0xFF269B71);
  static const Color crowdModerate = Color(0xFFE9A23B);
  static const Color crowdHigh = Color(0xFFE06B2D);
  static const Color crowdVeryHigh = Color(0xFFD9534F);

  // Delhi Metro line colors
  static const Color lineRed = Color(0xFFE53935);
  static const Color lineYellow = Color(0xFFFFD600);
  static const Color lineBlue = Color(0xFF1E88E5);
  static const Color lineGreen = Color(0xFF43A047);
  static const Color lineViolet = Color(0xFF8E24AA);
  static const Color lineOrange = Color(0xFFFF6F00);
  static const Color linePink = Color(0xFFE91E63);
  static const Color lineMagenta = Color(0xFFAD1457);
  static const Color lineAqua = Color(0xFF00ACC1);
  static const Color lineGrey = Color(0xFF757575);

  // Dividers / borders
  static const Color divider = Color(0xFFE4E9F0);
  static const Color border = Color(0xFFD0D9E5);
  static const Color borderFocused = Color(0xFF12A89D);

  // Overlay
  static const Color overlay = Color(0x40000000);
  static const Color shimmerBase = Color(0xFFE0E6ED);
  static const Color shimmerHighlight = Color(0xFFF5F7FA);

  // Dark theme
  static const Color darkBackground = Color(0xFF0F1923);
  static const Color darkSurface = Color(0xFF172333);
  static const Color darkSurfaceVariant = Color(0xFF1E2D3D);
  static const Color darkDivider = Color(0xFF263547);
  static const Color darkBorder = Color(0xFF2E4055);
  static const Color darkTextPrimary = Color(0xFFE8EEF5);
  static const Color darkTextSecondary = Color(0xFF8FA3B8);

  static Color lineColor(String lineId) {
    switch (lineId.toLowerCase()) {
      case 'red':
      case 'line1':
        return lineRed;
      case 'yellow':
      case 'line2':
        return lineYellow;
      case 'blue':
      case 'line3':
        return lineBlue;
      case 'green':
      case 'line5':
        return lineGreen;
      case 'violet':
      case 'line8':
        return lineViolet;
      case 'orange':
      case 'line9':
        return lineOrange;
      case 'pink':
      case 'line10':
        return linePink;
      case 'magenta':
      case 'line7':
        return lineMagenta;
      case 'aqua':
      case 'line11':
        return lineAqua;
      default:
        return lineGrey;
    }
  }
}
