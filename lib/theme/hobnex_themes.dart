import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HobnexThemeSpec {
  final String key;
  final String label;
  final String subtitle;
  final String backgroundImage;
  final IconData icon;
  final Color primary;
  final Color secondary;
  final Color cardTint;
  final Color inkColor;
  final Color surfaceTint;
  final String headingFontFamily;

  const HobnexThemeSpec({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.backgroundImage,
    required this.icon,
    required this.primary,
    required this.secondary,
    required this.cardTint,
    required this.inkColor,
    required this.surfaceTint,
    required this.headingFontFamily,
  });

  TextStyle headingStyle({
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w800,
    Color? color,
    double? letterSpacing,
  }) {
    final baseColor = color ?? inkColor;
    if (headingFontFamily == 'Fraunces') {
      return GoogleFonts.fraunces(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: baseColor,
        letterSpacing: letterSpacing ?? 0.2,
      );
    }
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: baseColor,
      letterSpacing: letterSpacing ?? 0.2,
    );
  }

  TextStyle bodyStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? inkColor,
      height: height,
    );
  }

  ThemeData toThemeData() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: inkColor,
      displayColor: inkColor,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: Colors.white,
        onSurface: inkColor,
      ),
      scaffoldBackgroundColor: surfaceTint,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: headingStyle(fontSize: 26, fontWeight: FontWeight.w800),
        headlineSmall: headingStyle(fontSize: 22, fontWeight: FontWeight.w800),
        titleLarge: headingStyle(fontSize: 19, fontWeight: FontWeight.w700),
        titleMedium: bodyStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        bodyMedium: bodyStyle(fontSize: 14, fontWeight: FontWeight.w500),
        bodySmall: bodyStyle(
          fontSize: 12.5,
          color: inkColor.withValues(alpha: 0.72),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: cardTint,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          color: inkColor,
        ),
      ),
    );
  }
}

class HobnexThemes {
  static const Map<String, HobnexThemeSpec> all = {
    'floral_pink': HobnexThemeSpec(
      key: 'floral_pink',
      label: 'Floral Pink',
      subtitle: 'Lily Blush & Polka',
      backgroundImage: 'assets/images/floral.bg.png',
      icon: Icons.local_florist_rounded,
      primary: Color(0xFFC86D8A), // Rose Lily pekat (kontras tinggi)
      secondary: Color(0xFFE69DB4), // Petal Blush
      cardTint: Color(0xFFFCEAF0), // Latar kad merah jambu lembut
      inkColor: Color(0xFF332125), // Coklat espresso (padan bintik polka)
      surfaceTint: Color(0xFFFFF8FA),
      headingFontFamily: 'Fraunces',
    ),
    'stars_blue': HobnexThemeSpec(
      key: 'stars_blue',
      label: 'Stars Blue',
      subtitle: 'Pastel Watercolor',
      backgroundImage: 'assets/images/stars.bg.jpg',
      icon: Icons.auto_awesome_rounded,
      primary: Color(0xFF4A78B5), // Deep Periwinkle (kontras tinggi)
      secondary: Color(0xFF89B0E0), // Watercolor Sky
      cardTint: Color(0xFFE4EFFC), // Latar kad biru lembut
      inkColor: Color(0xFF1F324D), // Biru kelasi gelap
      surfaceTint: Color(0xFFF6FAFF),
      headingFontFamily: 'Outfit',
    ),
  };

  static HobnexThemeSpec byKey(String key) {
    return all[key] ?? all['floral_pink']!;
  }
}