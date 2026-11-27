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

  const HobnexThemeSpec({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.cardTint,
  });
}

class HobnexThemes {
  static const Map<String, HobnexThemeSpec> all = {
    'floral_pink': HobnexThemeSpec(
      key: 'floral_pink',
      label: 'Floral Pink',
      subtitle: 'Lembut & ceria untuk perempuan',
      icon: Icons.local_florist,
      primary: Color(0xFFEC4899),
      secondary: Color(0xFFF43F5E),
      background: Color(0xFFFDF2F8),
      cardTint: Color(0xFFFCE7F3),
    ),
    'stars_blue': HobnexThemeSpec(
      key: 'stars_blue',
      label: 'Stars Blue',
      subtitle: 'Moden & bertenaga untuk lelaki',
      icon: Icons.auto_awesome,
      primary: Color(0xFF2563EB),
      secondary: Color(0xFF0EA5E9),
      background: Color(0xFFEFF6FF),
      cardTint: Color(0xFFDBEAFE),
    ),
    'natural_sage': HobnexThemeSpec(
      key: 'natural_sage',
      label: 'Natural Sage',
      subtitle: 'Tenang & neutral untuk semua (unisex)',
      icon: Icons.eco,
      primary: Color(0xFF2E7D32),
      secondary: Color(0xFF8D6E63),
      background: Color(0xFFF3F7F2),
      cardTint: Color(0xFFE4EFE3),
    ),
  };

  static HobnexThemeSpec byKey(String? key) {
    return all[key] ?? all['natural_sage']!;
  }
}
