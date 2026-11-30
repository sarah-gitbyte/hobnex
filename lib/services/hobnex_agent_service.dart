import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/hobnex_models.dart';

class HobnexAgentService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const List<Map<String, String>> twelveHobbyThemes = [
    {'name': 'Seni & Lukisan', 'icon': '🎨'},
    {'name': 'Kraf & DIY', 'icon': '✂️'},
    {'name': 'Fotografi & Videografi', 'icon': '📸'},
    {'name': 'Muzik & Audio', 'icon': '🎵'},
    {'name': 'Penulisan Kreatif', 'icon': '✍️'},
    {'name': 'Masakan & Pastri', 'icon': '🧁'},
    {'name': 'Berkebun & Alam', 'icon': '🌱'},
    {'name': 'Sukan & Kecergasan', 'icon': '🏃'},
    {'name': 'Teknologi & Koding', 'icon': '💻'},
    {'name': 'Permainan & Teka-teki', 'icon': '🧩'},
    {'name': 'Fesyen & Jahitan', 'icon': '🧵'},
    {'name': 'Koleksi & Origami', 'icon': '🦢'},
  ];

  static Future<GeneratedHobbyResult> generateAgenticHobby({
    required String selectedTheme,
    required double budget,
    required int freeMinutes,
    required String availableResources,
    required List<String> pastFeedbackHistory,
  }) async {
    if (_apiKey.trim().isEmpty) {
      return _wrapFallbackWithWarning(
        warning: 'Kunci API kosong! Pastikan guna --dart-define=GEMINI_API_KEY=...',
        selectedTheme: selectedTheme,
        budget: budget,
        freeMinutes: freeMinutes,
        availableResources: availableResources,
      );
    }

    try {
      final historyContext = pastFeedbackHistory.isEmpty
          ? 'Tiada sejarah cabaran lagi.'
          : pastFeedbackHistory.join('; ');

      final prompt = '''
Anda ialah pereka cabaran kreatif & jurulatih hobi untuk remaja dalam aplikasi HobNex.
Jana SATU cadangan hobi yang segar dan spesifik berdasarkan input pengguna:
- Tema: $selectedTheme
- Bajet: RM ${budget.toStringAsFixed(2)}
- Masa Luang: $freeMinutes minit
- Sumber Sedia Ada: ${availableResources.isEmpty ? 'Bahan asas di rumah' : availableResources}
- Sejarah Maklum Balas: $historyContext

SYARAT WAJIB:
1. "description" MESTI dalam Bahasa Melayu yang lengkap mengandungi:
   - Pengenalan menarik mengapa hobi ini menyeronokkan.
   - Bahagian "Cara-cara Bermula:" dengan 4 hingga 5 langkah bernombor (1., 2., 3., 4., 5.) yang jelas dan praktikal.
2. "custom_challenges" MESTI mengandungi 6 Mini Challenges yang SANGAT UNIK, "OUT-OF-THE-BOX", dan menyeronokkan seperti cabaran permainan (2 "low", 2 "mid", 2 "high"):
   - DILARANG menggunakan tajuk klise seperti "Langkah Mula" atau "Latihan Asas".
   - Gunakan mekanik cabaran kreatif berbeza bagi setiap cabaran (kekangan pelik, objek rawak, time-attack + twist, mashup dua gaya, transformasi bahan terbuang, dan karya penceritaan).

Pulangkan JSON SAHAJA mengikut struktur tepat ini:
{
  "theme_name": "$selectedTheme",
  "hobby_title": "Nama Hobi Spesifik",
  "description": "Pengenalan...\\n\\nCara-cara Bermula:\\n1. ...\\n2. ...\\n3. ...\\n4. ...",
  "required_materials": ["bahan 1", "bahan 2", "bahan 3"],
  "difficulty_level": "Mudah - Sederhana",
  "estimated_minutes": $freeMinutes,
  "next_hobby_suggestion": "Cadangan hobi lanjutan",
  "custom_challenges": [
    {"difficulty_level": "low", "title": "Tajuk Unik Low 1", "instruction": "Arahan cabaran...", "estimated_minutes": 10},
    {"difficulty_level": "low", "title": "Tajuk Unik Low 2", "instruction": "Arahan cabaran...", "estimated_minutes": 15},
    {"difficulty_level": "mid", "title": "Tajuk Unik Mid 1", "instruction": "Arahan cabaran...", "estimated_minutes": 25},
    {"difficulty_level": "mid", "title": "Tajuk Unik Mid 2", "instruction": "Arahan cabaran...", "estimated_minutes": 30},
    {"difficulty_level": "high", "title": "Tajuk Unik High 1", "instruction": "Arahan cabaran...", "estimated_minutes": 45},
    {"difficulty_level": "high", "title": "Tajuk Unik High 2", "instruction": "Arahan cabaran...", "estimated_minutes": 60}
  ]
}
''';

      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
      );

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': _apiKey.trim(),
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': 1.0,
          },
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }

      final bodyMap = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = bodyMap['candidates'] as List<dynamic>?;
      final rawText = candidates?[0]['content']['parts'][0]['text']?.toString() ?? '';

      final cleanJson = _extractJsonObject(rawText);
      final Map<String, dynamic> decoded = jsonDecode(cleanJson);

      final rawChallenges =
          (decoded['custom_challenges'] as List<dynamic>? ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .where((e) =>
                  (e['title']?.toString().isNotEmpty ?? false) &&
                  (e['instruction']?.toString().isNotEmpty ?? false))
              .toList();

      final hobbyTitle = decoded['hobby_title']?.toString() ??
          'Eksplorasi Kreatif $selectedTheme';

      return GeneratedHobbyResult(
        themeName: decoded['theme_name']?.toString() ?? selectedTheme,
        hobbyTitle: hobbyTitle,
        description: decoded['description']?.toString() ?? '',
        requiredMaterials: (decoded['required_materials'] as List<dynamic>? ??
                ['Bahan sedia ada'])
            .map((e) => e.toString())
            .toList(),
        difficultyLevel:
            decoded['difficulty_level']?.toString() ?? 'Mudah - Sederhana',
        estimatedMinutes:
            int.tryParse(decoded['estimated_minutes']?.toString() ?? '') ??
                freeMinutes,
        estimatedCost: (budget * 0.4).clamp(0.0, budget),
        nextHobbySuggestion: decoded['next_hobby_suggestion']?.toString() ??
            'Projek Lanjutan $selectedTheme',
        customChallenges: rawChallenges.isNotEmpty
            ? rawChallenges
            : generateThreeTierChallenges(
                hobbyTitle: hobbyTitle,
                baseMinutes: freeMinutes,
              ),
      );
    } catch (e) {
      debugPrint('❌ RALAT GEMINI API: $e');
      return _wrapFallbackWithWarning(
        warning: '$e',
        selectedTheme: selectedTheme,
        budget: budget,
        freeMinutes: freeMinutes,
        availableResources: availableResources,
      );
    }
  }

  static String _extractJsonObject(String raw) {
    final cleaned = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start != -1 && end != -1 && end > start) {
      return cleaned.substring(start, end + 1);
    }
    return cleaned;
  }

  static GeneratedHobbyResult _wrapFallbackWithWarning({
    required String warning,
    required String selectedTheme,
    required double budget,
    required int freeMinutes,
    required String availableResources,
  }) {
    final fallback = _buildDetailedFallbackHobby(
      selectedTheme: selectedTheme,
      budget: budget,
      freeMinutes: freeMinutes,
      availableResources: availableResources,
    );
    return GeneratedHobbyResult(
      themeName: fallback.themeName,
      hobbyTitle: '${fallback.hobbyTitle} (Mod Sandaran)',
      description: '⚠️ Info API: $warning\n\n${fallback.description}',
      requiredMaterials: fallback.requiredMaterials,
      difficultyLevel: fallback.difficultyLevel,
      estimatedMinutes: fallback.estimatedMinutes,
      estimatedCost: (0.4 * budget).clamp(0.0, budget),
      nextHobbySuggestion: fallback.nextHobbySuggestion,
      customChallenges: fallback.customChallenges,
    );
  }

  static GeneratedHobbyResult _buildDetailedFallbackHobby({
    required String selectedTheme,
    required double budget,
    required int freeMinutes,
    required String availableResources,
  }) {
    final resourcesText =
        availableResources.isEmpty ? 'bahan asas di rumah' : availableResources;
    final materialsList = availableResources.isEmpty
        ? ['Kertas', 'Pen / Pensel', 'Telefon pintar']
        : availableResources
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();

    final hobbyTitle = 'Eksperimen Kreatif $selectedTheme';
    final description =
        'Hobi ini direka khas mengikut bajet RM ${budget.toStringAsFixed(0)} dan masa $freeMinutes minit menggunakan $resourcesText.\n\n'
        'Cara-cara Bermula:\n'
        '1. Sediakan ruang kerja yang selesa dan kumpulkan semua bahan ($resourcesText).\n'
        '2. Pilih satu suasana atau emosi sebagai tema utama.\n'
        '3. Buat percubaan pantas selama 5 minit tanpa memikirkan kesempurnaan.\n'
        '4. Tambahkan elemen kejutan seperti tekstur pelik atau sudut baharu.\n'
        '5. Rakam gambar hasil karya anda untuk dikongsi ke Feed.';

    return GeneratedHobbyResult(
      themeName: selectedTheme,
      hobbyTitle: hobbyTitle,
      description: description,
      requiredMaterials: materialsList,
      difficultyLevel: 'Mudah - Sederhana',
      estimatedMinutes: freeMinutes,
      estimatedCost: (0.4 * budget).clamp(0.0, budget),
      nextHobbySuggestion: 'Cabaran Mashup $selectedTheme',
      customChallenges: generateThreeTierChallenges(
        hobbyTitle: hobbyTitle,
        baseMinutes: freeMinutes,
      ),
    );
  }

  static List<Map<String, dynamic>> generateThreeTierChallenges({
    required String hobbyTitle,
    required int baseMinutes,
  }) {
    final lowTime = max(10, (baseMinutes * 0.4).round());
    final midTime = max(20, (baseMinutes * 0.7).round());
    final highTime = max(35, baseMinutes);

    return [
      {
        'difficulty_level': 'low',
        'title': 'Cabaran Satu Garis / Tanpa Henti',
        'instruction':
            'Hasilkan satu draf mini $hobbyTitle tanpa berhenti atau memadam langsung dari mula hingga tamat.',
        'estimated_minutes': lowTime,
      },
      {
        'difficulty_level': 'low',
        'title': 'Misi Objek Rawak Sebelah Kiri',
        'instruction':
            'Pandang ke sebelah kiri anda sekarang. Ambil objek pertama yang anda nampak dan jadikan ia inspirasi utama dalam $hobbyTitle.',
        'estimated_minutes': lowTime + 5,
      },
      {
        'difficulty_level': 'mid',
        'title': 'Time-Attack + Syarat Kejutan',
        'instruction':
            'Tetapkan pemasa $midTime minit untuk menyiapkan $hobbyTitle, tetapi hanya gunakan maksimum 2 jenis bahan atau warna sahaja.',
        'estimated_minutes': midTime,
      },
      {
        'difficulty_level': 'mid',
        'title': 'Mashup Dua Dunia Bertentangan',
        'instruction':
            'Gabungkan konsep "Retro Klasik" dengan "Sains Fiksyen Masa Depan" ke dalam satu karya $hobbyTitle.',
        'estimated_minutes': midTime + 5,
      },
      {
        'difficulty_level': 'high',
        'title': 'Transformasi Bahan Terbuang (Upcycle Twist)',
        'instruction':
            'Cari satu barang terpakai di sekeliling anda dan ubahnya menjadi elemen penting dalam $hobbyTitle.',
        'estimated_minutes': highTime,
      },
      {
        'difficulty_level': 'high',
        'title': 'Kapsul Cerita Tanpa Kata',
        'instruction':
            'Cipta satu karya penuh $hobbyTitle yang menyampaikan sebuah cerita misteri tanpa menulis sebarang teks penerangan.',
        'estimated_minutes': highTime + 15,
      },
    ];
  }

  static String suggestNextHobbyAfterFeedback({
    required String currentHobby,
    required String currentTheme,
    required int enjoymentRating,
    required String mood,
    required String defaultNext,
  }) {
    if (enjoymentRating >= 4 && mood == 'Seronok') {
      return 'Tahap Lanjutan: $defaultNext (Teruskan momentum hebat anda dalam $currentTheme!)';
    } else if (mood == 'Sukar') {
      return 'Versi Santai: Eksplorasi Asas $currentTheme dengan langkah lebih ringkas';
    } else if (mood == 'Bosan' || enjoymentRating <= 2) {
      return 'Tukar Angin: Cuba tema baharu seperti Fotografi, Kraf DIY atau Muzik';
    }
    return defaultNext;
  }
}