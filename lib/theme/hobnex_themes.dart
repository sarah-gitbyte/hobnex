import 'package:flutter/material.dart';

class HobnexThemeSpec {
  final String key;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color primary;
  final Color secondary;
  final Color background;
  final Color cardTint;
  final String backgroundImage;

  const HobnexThemeSpec({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.cardTint,
    required this.backgroundImage,
  });
}

class HobnexThemes {
  static const Map<String, HobnexThemeSpec> all = {
    'floral_pink': HobnexThemeSpec(
      key: 'floral_pink',
      label: 'Floral Pink',
      subtitle: 'Lembut & ceria dengan corak bunga',
      icon: Icons.local_florist,
      primary: Color(0xFFF4729B), // Pastel Pink utama (gaya rujukan)
      secondary: Color(0xFFF89CB8), // Pastel Pink cerah untuk gradient
      background: Colors.white, // Latar belakang putih bersih
      cardTint: Color(0xFFFFE4EC), // Tint lembut untuk kad & pill
      backgroundImage: 'assets/images/floral.bg.jpg',
    ),
    'stars_blue': HobnexThemeSpec(
      key: 'stars_blue',
      label: 'Stars Blue',
      subtitle: 'Tenang & moden dengan corak bintang',
      icon: Icons.auto_awesome,
      primary: Color(0xFF5B9CF6), // Pastel Blue utama
      secondary: Color(0xFF88B9FA), // Pastel Blue cerah untuk gradient
      background: Colors.white, // Latar belakang putih bersih
      cardTint: Color(0xFFE0EEFF), // Tint biru lembut untuk kad & pill
      backgroundImage: 'assets/images/stars.bg.jpg',
    ),
  };

  static HobnexThemeSpec byKey(String? key) {
    return all[key] ?? all['floral_pink']!;
  }
}