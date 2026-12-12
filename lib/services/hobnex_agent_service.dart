import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/hobnex_models.dart';

class HobnexAgentService {
  static const String _geminiApiKey =
      'AQ.Ab8RN6LFvWB1f73se_OEmlVUetSxK1vyC0wvRvB0KPuMEEvG-Q';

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
    final cleanResources = availableResources.trim();

    if (apiKey.isEmpty) {
      throw Exception(isEn
          ? 'API Key is empty. Please enter your Gemini API key.'
          : 'API Key kosong. Sila masukkan kunci Gemini API anda.');
    }

    final budgetRule = isEn
        ? (budget <= 0
            ? 'Budget MYR 0.00: DO NOT suggest buying anything. Use ONLY items listed in Available resources with (RM 0.00 - Owned).'
            : 'Maximum budget MYR ${budget.toStringAsFixed(2)}: Any item ALREADY listed in Available resources ($cleanResources) MUST be labeled "(RM 0.00 - Owned)" and MUST NOT be charged any price. Only put a price (RM X.XX) on NEW extra items that must be bought, and total purchased cost MUST be <= MYR ${budget.toStringAsFixed(2)}.')
        : (budget <= 0
            ? 'Bajet RM 0.00: JANGAN cadangkan pembelian. Guna barang sedia ada sahaja dan tulis (RM 0.00 - Sedia Ada).'
            : 'Bajet maksimum RM ${budget.toStringAsFixed(2)}: Mana-mana barang yang SUDAH ADA dalam Sumber Sedia Ada ($cleanResources) WAJIB ditulis "(RM 0.00 - Sedia Ada)" dan TIDAK BOLEH dikenakan harga. Hanya letak harga tepat (RM X.XX) pada barang baharu tambahan yang perlu dibeli sahaja, dan jumlah pembelian mesti <= RM ${budget.toStringAsFixed(2)}.');

    final languageRule = isEn
        ? 'IMPORTANT: Write ALL JSON text values (hobby_title, description, required_materials, next_hobby_suggestion, and all 3 challenges title & instruction) in natural, clear, detailed English.'
        : 'PENTING: Tulis SEMUA nilai teks JSON (hobby_title, description, required_materials, next_hobby_suggestion, dan tajuk serta arahan semua 3 cabaran) dalam Bahasa Melayu yang jelas, mesra, dan terperinci.';

    final prompt = '''
You are an expert, practical AI hobby coach for the HobNex app.
Recommend ONE creative, fun, and safe micro-hobby activity based on the user's input:
- Selected theme: $displayTheme
- Maximum budget: RM ${budget.toStringAsFixed(2)}
- Free time: $freeMinutes minutes
- Available resources (ALREADY OWNED BY USER): ${cleanResources.isEmpty ? (isEn ? 'None specified' : 'Tiada dinyatakan') : cleanResources}
- Budget & resource rule: $budgetRule
- Past feedback history: ${pastFeedbackHistory.isEmpty ? (isEn ? 'None' : 'Tiada') : pastFeedbackHistory.join('; ')}
- $languageRule

CRITICAL OUTPUT RULES:
1. "description" MUST start with a 1-sentence goal, followed by clear numbered step-by-step instructions (Langkah 1, Langkah 2, Langkah 3, Langkah 4) separated by \\n so the user knows exact steps from start to finish.
2. "required_materials" MUST list owned items from Available resources as "Item (RM 0.00 - Sedia Ada)" first, and ONLY add priced items "(RM X.XX)" if truly needed and within budget. Never charge for items already listed in Available resources.
3. Each of the 3 "challenges" MUST be detailed, actionable, and progressive—not vague one-liners. Include exact steps, creative constraints, and completion proof in "instruction".

MUST reply in valid JSON format only with this exact structure:
{
  "theme_name": "$displayTheme",
  "hobby_title": "${isEn ? 'Catchy specific hobby title' : 'Nama hobi spesifik yang menarik'}",
  "description": "${isEn ? 'Goal: ...\\nStep 1: ...\\nStep 2: ...\\nStep 3: ...\\nStep 4: ...' : 'Objektif: ...\\nLangkah 1: ...\\nLangkah 2: ...\\nLangkah 3: ...\\nLangkah 4: ...'}",
  "required_materials": ["${isEn ? 'Paper (RM 0.00 - Owned)' : 'Kertas (RM 0.00 - Sedia Ada)'}"],
  "difficulty_level": "Beginner",
  "estimated_minutes": $freeMinutes,
  "estimated_cost": 0.00,
  "next_hobby_suggestion": "${isEn ? 'Specific follow-up hobby if user enjoys this' : 'Cadangan hobi susulan spesifik jika pengguna suka hobi ini'}",
  "challenges": [
    {
      "difficulty_level": "low",
      "title": "${isEn ? 'Easy Mission: ...' : 'Misi Mudah: ...'}",
      "instruction": "${isEn ? '• Step-by-step: ...\\n• Target & Tip: ...\\n• Proof: ...' : '• Langkah demi langkah: ...\\n• Sasaran & Tip: ...\\n• Bukti siap: ...'}",
      "estimated_minutes": ${(freeMinutes * 0.5).round().clamp(5, 45)}
    },
    {
      "difficulty_level": "mid",
      "title": "${isEn ? 'Medium Mission: ...' : 'Misi Sederhana: ...'}",
      "instruction": "${isEn ? '• Step-by-step: ...\\n• Creative Twist: ...\\n• Proof: ...' : '• Langkah demi langkah: ...\\n• Cabaran Kreatif: ...\\n• Bukti siap: ...'}",
      "estimated_minutes": $freeMinutes
    },
    {
      "difficulty_level": "high",
      "title": "${isEn ? 'High Mission: ...' : 'Misi Tinggi: ...'}",
      "instruction": "${isEn ? '• Step-by-step: ...\\n• Quality Standard: ...\\n• Proof: ...' : '• Langkah demi langkah: ...\\n• Standard Kualiti: ...\\n• Bukti siap: ...'}",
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

    const fallbackModels = [
      'gemini-3.5-flash-lite',
      'gemini-3-flash-preview',
      'gemini-2.5-flash-lite',
    ];

    http.Response? response;
    String lastErrorBody = '';
    int lastStatusCode = 0;

    for (final modelName in fallbackModels) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
      );

      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: payload,
          )
          .timeout(const Duration(seconds: 25));

      debugPrint('Gemini [$modelName] HTTP Status: ${res.statusCode}');
      if (res.statusCode == 200) {
        response = res;
        break;
      }

      lastStatusCode = res.statusCode;
      lastErrorBody = res.body;

      if (res.statusCode == 503 || res.statusCode == 429) {
        await Future.delayed(const Duration(milliseconds: 1500));
        continue;
      }

      if (res.statusCode == 404) {
        continue;
      }

      throw Exception('Gemini error ${res.statusCode}: ${res.body}');
    }

    if (response == null) {
      throw Exception('Gemini error $lastStatusCode: $lastErrorBody');
    }

    final outer = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = outer['candidates'] as List<dynamic>?;
    final content = (candidates?.first as Map<String, dynamic>?)?['content']
        as Map<String, dynamic>?;
    final rawText = ((content?['parts'] as List<dynamic>?)?.first
            as Map<String, dynamic>?)?['text']
        ?.toString();

    if (rawText == null || rawText.trim().isEmpty) {
      throw Exception(
          isEn ? 'Empty Gemini response.' : 'Respons teks Gemini kosong.');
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
        [
          isEn
              ? 'Existing items (RM 0.00 - Owned)'
              : 'Bahan sedia ada (RM 0.00 - Sedia Ada)'
        ];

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
              ? 'Goal: Explore a relaxing creative activity.\nStep 1: Prepare your available tools.\nStep 2: Create a basic draft.\nStep 3: Add creative details.\nStep 4: Review and tidy up your final piece.'
              : 'Objektif: Terokai aktiviti kreatif santai mengikut masa dan bahan anda.\nLangkah 1: Sediakan semua bahan yang ada di ruang kerja.\nLangkah 2: Hasilkan lakaran atau bentuk asas terlebih dahulu.\nLangkah 3: Tambah perincian kreatif mengikut gaya anda.\nLangkah 4: Kemaskan hasil akhir dan ambil gambar.'),
      requiredMaterials: materials,
      difficultyLevel: data['difficulty_level']?.toString() ?? 'Beginner',
      estimatedMinutes:
          int.tryParse(data['estimated_minutes']?.toString() ?? '') ??
              freeMinutes,
      estimatedCost:
          double.tryParse(data['estimated_cost']?.toString() ?? '') ?? 0.0,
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
              '• Step-by-step: 1) Arrange your materials neatly. 2) Follow the basic technique to make one simple prototype.\n• Target & Tip: Focus on neat edges and steady control rather than speed.\n• Proof: Take 1 clear photo of your finished basic piece.',
          'estimated_minutes': (baseMinutes * 0.5).round().clamp(5, 45),
        },
        {
          'difficulty_level': 'mid',
          'title': 'Medium Mission: $hobbyTitle Creative Variation',
          'instruction':
              '• Step-by-step: 1) Build on your first design. 2) Combine at least 2 different patterns, folds, or textures.\n• Creative Twist: Introduce symmetry or layered depth to make it stand out.\n• Proof: Capture a close-up photo showing the two combined techniques.',
          'estimated_minutes': baseMinutes,
        },
        {
          'difficulty_level': 'high',
          'title': 'High Mission: Complete $hobbyTitle Showcase',
          'instruction':
              '• Step-by-step: 1) Plan a complete themed piece from scratch. 2) Execute with clean finishing and zero rough edges.\n• Quality Standard: Ensure balanced proportions and presentation-ready neatness.\n• Proof: Photograph the final showcase under bright lighting and post to Feed.',
          'estimated_minutes': (baseMinutes * 1.4).round().clamp(15, 90),
        },
      ];
    }

    return [
      {
        'difficulty_level': 'low',
        'title': 'Misi Mudah: Asas $hobbyTitle',
        'instruction':
            '• Langkah demi langkah: 1) Susun bahan sedia ada di meja. 2) Hasilkan satu percubaan asas mengikut langkah pertama hobi ini.\n• Sasaran & Tip: Utamakan kekemasan lipatan atau potongan berbanding kelajuan.\n• Bukti siap: Ambil 1 gambar jelas hasil percubaan asas anda.',
        'estimated_minutes': (baseMinutes * 0.5).round().clamp(5, 45),
      },
      {
        'difficulty_level': 'mid',
        'title': 'Misi Sederhana: Variasi Kreatif $hobbyTitle',
        'instruction':
            '• Langkah demi langkah: 1) Gunakan teknik asas tadi. 2) Gabungkan sekurang-kurangnya 2 corak, bentuk, atau lapisan berbeza.\n• Cabaran Kreatif: Hasilkan rekaan simetri atau corak berulang yang kemas.\n• Bukti siap: Ambil gambar jarak dekat yang menunjukkan gabungan dua teknik tersebut.',
        'estimated_minutes': baseMinutes,
      },
      {
        'difficulty_level': 'high',
        'title': 'Misi Tinggi: Karya Penuh $hobbyTitle',
        'instruction':
            '• Langkah demi langkah: 1) Rancang satu karya lengkap bertema pilihan anda. 2) Siapkan dari awal hingga akhir dengan kemasan terperinci.\n• Standard Kualiti: Pastikan potongan/susunan seimbang, bersih, dan sedia dipamerkan.\n• Bukti siap: Ambil gambar hasil akhir di tempat bercahaya terang dan muat naik ke Feed.',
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
        (mood == 'Seronok' ||
            mood == 'Biasa' ||
            mood == 'Fun' ||
            mood == 'Okay')) {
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