import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const dark = Color(0xFF14281F);
  static const forest = Color(0xFF173E30);
  static const leaf = Color(0xFF2F7A47);
  static const mint = Color(0xFF8FD694);
  static const amber = Color(0xFFE8B94F);
  static const cream = Color(0xFFF6F1E5);
  static const soil = Color(0xFF76583B);
  static const teal = Color(0xFF168C85);
  static const sunrise = Color(0xFFFBE7B0);
  static const line = Color(0xFFE2D8C0);
  static const muted = Color(0xFF55665B);
  static const pale = Color(0xFFDFEBD6);
  static const red = Color(0xFFB3412E);
  static const redPale = Color(0xFFF6DDD7);
  static const amberPale = Color(0xFFF3E3B8);
}

ThemeData buildTheme(String lang) {
  final urdu = lang == 'ur' || lang == 'ps';
  var base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.forest, primary: C.forest, secondary: C.amber, surface: C.cream),
    scaffoldBackgroundColor: C.cream,
  );
  final text = urdu
      ? GoogleFonts.notoNastaliqUrduTextTheme(base.textTheme).apply(bodyColor: C.dark, displayColor: C.dark, heightFactor: 1.0)
      : GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(bodyColor: C.dark, displayColor: C.dark);
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, scrolledUnderElevation: 0, foregroundColor: C.dark, elevation: 0, centerTitle: false, titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: C.dark)),
  );
}
