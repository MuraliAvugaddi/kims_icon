// theme.dart — the hospital logo colours (teal + crimson) and small colour helpers
import 'package:flutter/material.dart';

class Brand {
  static const teal = Color(0xFF0C6C90);
  static const tealDark = Color(0xFF084B66);
  static const tealSoft = Color(0xFFE3F1F6);
  static const crimson = Color(0xFFBE2A4F);
  static const crimsonSoft = Color(0xFFF9E3E9);
  static const green = Color(0xFF1E9E5E);
  static const greenSoft = Color(0xFFDDF4E8);
  static const amber = Color(0xFFE0A21B);
  static const amberSoft = Color(0xFFFDF1D2);
  static const blue = Color(0xFF2F9BDB);
  static const blueSoft = Color(0xFFDCEEFA);
  static const grey = Color(0xFF6B7F8A);
  static const greySoft = Color(0xFFE9EEF1);
  static const ink = Color(0xFF12303D);
  static const muted = Color(0xFF5C7280);
  static const bg = Color(0xFFF3F8FA);
  static const line = Color(0xFFDDE7EC);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Brand.teal, brightness: Brightness.light)
      .copyWith(primary: Brand.teal, onPrimary: Colors.white, secondary: Brand.crimson, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.bg,
    dividerColor: Brand.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FBFC),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Brand.line, width: 1.2)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCFDDE4), width: 1.2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Brand.teal, width: 2)),
    ),
    snackBarTheme: SnackBarThemeData(backgroundColor: Brand.ink, contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
  );
}

// ----- bed status colours -----
Color statusColor(String s) {
  switch (s) {
    case 'AVAILABLE':
      return Brand.green;
    case 'OCCUPIED':
      return Brand.crimson;
    case 'NEEDS_CLEANING':
      return Brand.amber;
    case 'CLEANING':
      return Brand.blue;
    default:
      return Brand.grey;
  }
}

Color statusSoft(String s) {
  switch (s) {
    case 'AVAILABLE':
      return Brand.greenSoft;
    case 'OCCUPIED':
      return Brand.crimsonSoft;
    case 'NEEDS_CLEANING':
      return Brand.amberSoft;
    case 'CLEANING':
      return Brand.blueSoft;
    default:
      return Brand.greySoft;
  }
}

String statusLabel(String s) {
  switch (s) {
    case 'AVAILABLE':
      return 'Free';
    case 'OCCUPIED':
      return 'Occupied';
    case 'NEEDS_CLEANING':
      return 'Needs cleaning';
    case 'CLEANING':
      return 'Cleaning';
    default:
      return 'Maintenance';
  }
}
