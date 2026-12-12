import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/hobnex_models.dart';

class HobnexAgentService {
  static const String _geminiApiKey =
      'AQ.Ab8RN6LiGbGvnd_BmZokbYUTn_x4qmriprYs8YLH54BNA9EloQ';

  static const List<Map<String, String>> twelveHobbyThemes = [
    {'name': 'Seni & Lukisan', 'en': 'Art & Drawing', 'icon': '🎨'},
    {'name': 'Kraf & DIY', 'en': 'Crafts & DIY', 'icon': '✂️'},
    {'name': 'Fotografi & Videografi', 'en': 'Photography & Videography', 'icon': '📸'},
    {'name': 'Muzik & Audio', 'en': 'Music & Audio', 'icon': '🎵'},
    {'name': 'Penulisan Kreatif', 'en': 'Creative Writing', 'icon': '✍️'},
    {'name': 'Masakan & Pastri', 'en': 'Cooking & Baking', 'icon': '🧁'},
    {'name': 'Berkebun & Alam', 'en': 'Gardening & Nature', 'icon': '🌱'},
    {'name': 'Sukan & Kecergasan', 'en': 'Sports & Fitness', 'icon': '🏃'},
    {'name': 'Teknologi & Koding', 'en': 'Tech & Coding', 'icon': '💻'},
    {'name': 'Permainan & Teka-teki', 'en': 'Games & Puzzles', 'icon': '🧩'},
    {'name': 'Fesyen & Jahitan', 'en': 'Fashion & Sewing', 'icon': '🧵'},
    {'name': 'Koleksi & Origami', 'en': 'Collecting & Origami', 'icon': '🦢'},
  ];

  static String localizeThemeName(String rawTheme, String locale) {
    final isEn = locale == 'en';
    for (final item in twelveHobbyThemes) {
      if (item['name'] == rawTheme || item['en'] == rawTheme) {
        return isEn ? (item['en'] ?? rawTheme) : (item['name'] ?? rawTheme);
      }
    }
    return rawTheme;
  }

  static Future<GeneratedHobbyResult> generateAgenticHobby({
    required String selectedTheme,
    required double budget,
    required int freeMinutes,
    required String availableResources,
    List<String> pastFeedbackHistory = const [],
    String locale = 'ms',
  }) async {
    final apiKey = _geminiApiKey.trim();
    final isEn = locale == 'en';
    final displayTheme = localizeThemeName(selectedTheme, locale);

    if (apiKey.isEmpty) {
      throw Exception(isEn
          ? 'API Key is empty. Please enter your AQ. key.'
          : 'API Key kosong. Sila masukkan kunci AQ. anda.');
    }

    final budgetRule = isEn
        ? (budget <= 0
            ? 'Budget MYR 0.00: DO NOT suggest buying anything. Use existing household items only.'
            : 'Maximum budget MYR ${budget.toStringAsFixed(2)}: TOTAL COST OF ALL PURCHASED ITEMS MUST BE <= MYR ${budget.toStringAsFixed(2)}. Write exact prices in (RM X.XX) format without ~ symbols.')
        : (budget <= 0
            ? 'Bajet RM 0.00: JANGAN cadangkan pembelian. Guna barang sedia ada sahaja.'
            : 'Bajet maksimum RM ${budget.toStringAsFixed(2)}: JUMLAH HARGA SEMUA BARANG DIBELI MESTI <= RM ${budget.toStringAsFixed(2)}. Tulis harga tepat dalam format (RM X.XX) tanpa simbol ~ atau anggaran.');

    final languageRule = isEn
        ? 'IMPORTANT: Write ALL JSON text values (hobby_title, description, required_materials, next_hobby_suggestion, and all 3 challenges title & instruction) in natural, clear English.'
        : 'PENTING: Tulis SEMUA nilai teks JSON (hobby_title, description, required_materials, next_hobby_suggestion, dan tajuk serta arahan semua 3 cabaran) dalam Bahasa Melayu yang jelas.';

    final prompt = '''
You are a creative AI hobby coach for the HobNex app.
Recommend ONE practical, fun, and safe micro-hobby activity based on the user's input:
- Selected theme: $displayTheme
- Maximum budget: RM ${budget.toStringAsFixed(2)}
- Free time: $freeMinutes minutes
- Available resources: ${availableResources.isEmpty ? (isEn ? 'Basic household items' : 'Bahan asas di rumah') : availableResources}
- Budget rule: $budgetRule
- Past feedback history: ${pastFeedbackHistory.isEmpty ? (isEn ? 'None' : 'Tiada') : pastFeedbackHistory.join('; ')}
- $languageRule

MUST reply in valid JSON format only with this exact structure:
{
  "theme_name": "$displayTheme",
  "hobby_title": "${isEn ? 'Catchy hobby title' : 'Nama hobi yang menarik'}",
  "description": "${isEn ? 'Clear purpose and brief overview (3-4 sentences)' : 'Tujuan dan langkah ringkas yang sangat jelas (3-4 ayat)'}",
  "required_materials": ["${isEn ? 'Item Name (RM 3.00)' : 'Nama Barang (RM 3.00)'}"],
  "difficulty_level": "Beginner",
  "estimated_minutes": $freeMinutes,
  "estimated_cost": $budget,
  "next_hobby_suggestion": "${isEn ? 'Follow-up hobby suggestion if user enjoys this' : 'Cadangan hobi susulan jika pengguna suka hobi ini'}",
  "challenges": [
    {
      "difficulty_level": "low",
      "title": "${isEn ? 'Easy Mission: ...' : 'Misi Mudah: ...'}",
      "instruction": "${isEn ? '• Do: ...\\n• Goal: ...' : '• Buat: ...\\n• Sasaran: ...'}",
      "estimated_minutes": ${(freeMinutes * 0.5).round().clamp(5, 45)}
    },
    {
      "difficulty_level": "mid",
      "title": "${isEn ? 'Medium Mission: ...' : 'Misi Sederhana: ...'}",
      "instruction": "${isEn ? '• Do: ...\\n• Goal: ...' : '• Buat: ...\\n• Sasaran: ...'}",
      "estimated_minutes": $freeMinutes
    },
    {
      "difficulty_level": "high",
      "title": "${isEn ? 'High Mission: ...' : 'Misi Tinggi: ...'}",
      "instruction": "${isEn ? '• Do: ...\\n• Goal: ...' : '• Buat: ...\\n• Sasaran: ...'}",
      "estimated_minutes": ${(freeMinutes * 1.4).round().clamp(15, 90)}
    }
  ]
}
''';

    final payload = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.7,
        'responseMimeType': 'application/json',
      },
    });

    final uri = Uri.parse(
      'https://aiplatform.googleapis.com/v1/publishers/google/models/gemini-2.5-flash:generateContent?key=$apiKey',
    );

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: payload,
        )
        .timeout(const Duration(seconds: 25));

    debugPrint('Gemini HTTP Status: ${response.statusCode}');
    if (response.statusCode != 200) {
      throw Exception('Gemini error ${response.statusCode}: ${response.body}');
    }

    final outer = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = outer['candidates'] as List<dynamic>?;
    final content = (candidates?.first as Map<String, dynamic>?)?['content']
        as Map<String, dynamic>?;
    final rawText = ((content?['parts'] as List<dynamic>?)?.first
            as Map<String, dynamic>?)?['text']
        ?.toString();

    if (rawText == null || rawText.trim().isEmpty) {
      throw Exception(isEn ? 'Empty Gemini response.' : 'Respons teks Gemini kosong.');
    }

    final cleanJson = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .replaceAll('~', '')
        .trim();
    final data = jsonDecode(cleanJson) as Map<String, dynamic>;

    final materials = (data['required_materials'] as List<dynamic>?)
            ?.map((e) => e.toString().replaceAll('~', ''))
            .toList() ??
        [isEn ? 'Existing items (RM 0.00)' : 'Bahan sedia ada (RM 0.00)'];

    final rawChallenges = (data['challenges'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];

    return GeneratedHobbyResult(
      themeName: data['theme_name']?.toString() ?? displayTheme,
      hobbyTitle: data['hobby_title']?.toString() ??
          (isEn ? 'Explore $displayTheme' : 'Eksplorasi $displayTheme'),
      description: data['description']?.toString() ??
          (isEn
              ? 'Relaxing creative activity tailored to your time and resources.'
              : 'Aktiviti kreatif santai mengikut masa dan sumber anda.'),
      requiredMaterials: materials,
      difficultyLevel: data['difficulty_level']?.toString() ?? 'Beginner',
      estimatedMinutes:
          int.tryParse(data['estimated_minutes']?.toString() ?? '') ??
              freeMinutes,
      estimatedCost:
          double.tryParse(data['estimated_cost']?.toString() ?? '') ?? budget,
      nextHobbySuggestion: data['next_hobby_suggestion']?.toString() ??
          (isEn ? 'Try a new theme variation' : 'Cuba variasi tema baharu'),
      customChallenges: rawChallenges.isNotEmpty
          ? rawChallenges
          : generateThreeTierChallenges(
              hobbyTitle: data['hobby_title']?.toString() ?? displayTheme,
              baseMinutes: freeMinutes,
              locale: locale,
            ),
    );
  }

  static List<Map<String, dynamic>> generateThreeTierChallenges({
    required String hobbyTitle,
    required int baseMinutes,
    String locale = 'ms',
  }) {
    final isEn = locale == 'en';
    if (isEn) {
      return [
        {
          'difficulty_level': 'low',
          'title': 'Easy Mission: $hobbyTitle Basics',
          'instruction':
              '• Do: Prepare your materials and make a quick first attempt.\n• Goal: Complete neatly.',
          'estimated_minutes': (baseMinutes * 0.5).round().clamp(5, 45),
        },
        {
          'difficulty_level': 'mid',
          'title': 'Medium Mission: $hobbyTitle Variation',
          'instruction':
              '• Do: Combine 2 different techniques or patterns on $hobbyTitle.\n• Goal: Add creative details.',
          'estimated_minutes': baseMinutes,
        },
        {
          'difficulty_level': 'high',
          'title': 'High Mission: Full $hobbyTitle Creation',
          'instruction':
              '• Do: Finish a complete piece and take a clear photo.\n• Goal: Share to Feed.',
          'estimated_minutes': (baseMinutes * 1.4).round().clamp(15, 90),
        },
      ];
    }

    return [
      {
        'difficulty_level': 'low',
        'title': 'Misi Mudah: Asas $hobbyTitle',
        'instruction':
            '• Buat: Sediakan bahan dan hasilkan percubaan pertama yang ringkas.\n• Sasaran: Siap dengan kemas.',
        'estimated_minutes': (baseMinutes * 0.5).round().clamp(5, 45),
      },
      {
        'difficulty_level': 'mid',
        'title': 'Misi Sederhana: Variasi $hobbyTitle',
        'instruction':
            '• Buat: Gabungkan 2 teknik atau corak berbeza pada $hobbyTitle.\n• Sasaran: Tambah perincian kreatif.',
        'estimated_minutes': baseMinutes,
      },
      {
        'difficulty_level': 'high',
        'title': 'Misi Tinggi: Karya Penuh $hobbyTitle',
        'instruction':
            '• Buat: Siapkan hasil akhir lengkap dan ambil gambar terang.\n• Sasaran: Kongsi ke Feed.',
        'estimated_minutes': (baseMinutes * 1.4).round().clamp(15, 90),
      },
    ];
  }

  static String suggestNextHobbyAfterFeedback({
    required String currentHobby,
    required String currentTheme,
    required int enjoymentRating,
    required String mood,
    required String defaultNext,
    String locale = 'ms',
  }) {
    final isEn = locale == 'en';
    if (enjoymentRating >= 4 &&
        (mood == 'Seronok' || mood == 'Biasa' || mood == 'Fun' || mood == 'Okay')) {
      return isEn
          ? 'Advanced Level $currentHobby ($defaultNext)'
          : 'Tahap Lanjutan $currentHobby ($defaultNext)';
    }
    if (mood == 'Sukar' || mood == 'Hard') {
      return isEn
          ? 'Relaxed 10-Min Version in $currentTheme'
          : 'Versi Santai 10-Minit dalam tema $currentTheme';
    }
    return isEn
        ? 'Switch to a new theme other than $currentTheme for fresh ideas'
        : 'Tukar ke tema baharu selain $currentTheme untuk kesegaran idea';
  }
}