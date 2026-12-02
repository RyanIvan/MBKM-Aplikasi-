import 'package:flutter/material.dart';

import 'animasi.dart';

/// Warna diambil dari app.css web MIKRO-NET biar aplikasi & web kelihatan satu keluarga.
class Warna {
  static const primer = Color(0xFF1E4483);
  static const aksen = Color(0xFFF3C54D);
  static const biru = Color(0xFF4493E2);
  static const tinta = Color(0xFF0E1F45);
  static const latar = Color(0xFFF4F8FD);
  static const permukaan2 = Color(0xFFEAF3FD);
  static const redup = Color(0xFF4A5F87);
  static const garis = Color(0xFFD3E0F2);
  static const hero = Color(0xFF12295F);
  static const ok = Color(0xFF1B6B43);
  static const bahaya = Color(0xFFB42318);

  static const gradasiHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF12295F), Color(0xFF1C3B7B), Color(0xFF2455A6)],
  );
}

ThemeData temaMikronet() {
  final skema = ColorScheme.fromSeed(seedColor: Warna.primer, primary: Warna.primer, secondary: Warna.aksen, surface: Colors.white, error: Warna.bahaya);
  return ThemeData(
    useMaterial3: true,
    colorScheme: skema,
    scaffoldBackgroundColor: Warna.latar,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: TransisiGeser(), TargetPlatform.iOS: TransisiGeser()}),
    appBarTheme: const AppBarTheme(
      backgroundColor: Warna.hero,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Warna.garis),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Warna.garis),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Warna.garis),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Warna.primer, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Warna.primer,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Warna.permukaan2,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
    ),
  );
}
