import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(
    0xFF0F766E,
  );
  static const Color primaryBright = Color(
    0xFF0D9488,
  );
  static const Color primaryContainer = Color(0xFFE6F4F1);
  static const Color onPrimaryContainer = Color(0xFF0F766E);

  static const Color secondary = Color(0xFF1E293B);
  static const Color tertiary = Color(0xFF64748B);
  static const Color onSurfaceVariant = Color(0xFF475569);

  static const Color surface = Color(0xFFF4F6F8);
  static const Color card = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFFE2E8F0);
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color unselected = Color(0xFF94A3B8);

  static const Color errorContainer = Color(0xFFFEF2F2);
  static const Color onErrorContainer = Color(0xFF991B1B);
  static const Color error = Color(0xFFBA1A1A);

  static const Color neutralContainer = Color(0xFFF1F5F9);
}

class AppRadius {
  AppRadius._();

  static const double micro = 8;
  static const double core = 16;
  static const double capsule = 28;
}

class AppShadows {
  AppShadows._();

  static const List<BoxShadow> level1 = [
    BoxShadow(color: Color(0x0D0F172A), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x080F172A), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> level2 = [
    BoxShadow(color: Color(0x140F172A), blurRadius: 24, offset: Offset(0, 8)),
  ];
}
