import '../models/hobnex_models.dart';

class HobnexAgentService {
  static const List<Map<String, String>> twelveHobbyThemes = [
    {'name': 'Seni Lukis & Ilustrasi', 'icon': '🎨'},
    {'name': 'Kraf Kertas & Origami', 'icon': '📄'},
    {'name': 'Fotografi & Videografi', 'icon': '📸'},
    {'name': 'Penulisan & Journaling', 'icon': '✍️'},
    {'name': 'Muzik & Irama', 'icon': '🎵'},
    {'name': 'Koding & Logik Digital', 'icon': '💻'},
    {'name': 'Kecergasan & Regangan', 'icon': '🏃'},
    {'name': 'Masakan & Minuman Ringkas', 'icon': '🍹'},
    {'name': 'Tanaman Mini & Alam', 'icon': '🌱'},
    {'name': 'Teka-teki & Strategi', 'icon': '🧩'},
    {'name': 'Fesyen & DIY Aksesori', 'icon': '🧶'},
    {'name': 'Reka Bentuk & Kaligrafi', 'icon': '✒️'},
  ];

  static GeneratedHobbyResult generateHobbyRecommendation({
    required String selectedTheme,
    required double budget,
    required int freeMinutes,
    required String availableResources,
  }) {
    final resLower = availableResources.toLowerCase();
    final hasWatercolor =
        resLower.contains('cat air') || resLower.contains('watercolor');
    final hasColorPaper =
        resLower.contains('kertas warna') || resLower.contains('origami');
    final hasPhone =
        resLower.contains('telefon') || resLower.contains('kamera');

    String title;
    String desc;
    List<String> materials;
    String nextHobby;

    switch (selectedTheme) {
      case 'Seni Lukis & Ilustrasi':
        if (hasWatercolor || budget >= 10) {
          title = 'Lakaran Cat Air Pastel (Mini Postcard)';
          desc =
              'Menghasilkan poskad pemandangan atau corak abstrak ringkas menggunakan teknik sapuan basah-atas-basah.';
          materials = [
            if (hasWatercolor) 'Cat air sedia ada' else 'Set cat air asas',
            'Kertas tebal / kertas lukisan',
            'Berus & bekas air',
          ];
          nextHobby = 'Kaligrafi Moden & Brush Lettering';
        } else {
          title = 'Doodle Art & Lakaran Pensel';
          desc =
              'Melukis corak geometri dan karakter ringkas tanpa memerlukan peralatan mahal.';
          materials = ['Pensel / pen hitam', 'Kertas A4 atau buku nota'];
          nextHobby = 'Lakaran Cat Air Pastel';
        }
        break;

      case 'Kraf Kertas & Origami':
        title = hasColorPaper
            ? 'Origami Modular & Penanda Buku 3D'
            : 'Kraf Lipatan Kertas Geometrik';
        desc =
            'Membina bentuk haiwan, bintang, dan penanda buku kreatif melalui teknik lipatan tepat.';
        materials = [
          if (hasColorPaper)
            'Kertas warna sedia ada'
          else
            'Kertas A4 dipotong segi empat',
          'Pembaris & gunting',
        ];
        nextHobby = 'Scrapbooking & Kad Ucapan DIY';
        break;

      case 'Fotografi & Videografi':
        title = 'Fotografi Cahaya Semula Jadi & Komposisi';
        desc =
            'Merakam objek harian menggunakan sudut dramatik, pantulan, dan aturan pertiga.';
        materials = [
          if (hasPhone) 'Kamera telefon sedia ada' else 'Telefon pintar',
          'Cahaya tingkap / luar rumah',
        ];
        nextHobby = 'Suntingan Video Pendek Sinematik';
        break;

      case 'Penulisan & Journaling':
        title = 'Creative Micro-Story & Aesthetic Journal';
        desc =
            'Menulis cerita pendek 150 patah perkataan dan menghias muka surat jurnal harian.';
        materials = ['Buku nota', 'Pen warna / highlighter', 'Kertas terpakai'];
        nextHobby = 'Penulisan Skrip & Puisi Moden';
        break;

      case 'Muzik & Irama':
        title = 'Beatboxing Asas & Latihan Ritma';
        desc =
            'Melatih corak tempo, ketukan meja, dan irama asas menggunakan aplikasi metronom percuma.';
        materials = [
          'Telefon pintar (aplikasi metronom percuma)',
          'Fon telinga'
        ];
        nextHobby = 'Susunan Muzik Digital (Beatmaking)';
        break;

      case 'Koding & Logik Digital':
        title = 'Permainan Mini Logik & Kuiz Interaktif';
        desc =
            'Membina logik syarat dan fungsi ringkas untuk menghasilkan kuiz interaktif.';
        materials = ['Komputer riba / telefon', 'Pelayar web percuma'];
        nextHobby = 'Reka Bentuk Antaramuka UI/UX Aplikasi';
        break;

      case 'Kecergasan & Regangan':
        title = 'Rutinan Mobility & Calisthenics Asas';
        desc =
            'Senaman berat badan dan regangan postur yang boleh dilakukan di bilik dalam masa singkat.';
        materials = ['Tikar / permukaan selesa', 'Botol air'];
        nextHobby = 'Lompat Tali (Jump Rope) Gaya Bebas';
        break;

      case 'Masakan & Minuman Ringkas':
        title = 'Mocktail Buah Segar & Snek Tanpa Bakar';
        desc =
            'Menyediakan minuman berlapis dan snek sihat menggunakan bahan dapur yang sedia ada.';
        materials = ['Buah / kordial sedia ada', 'Ais & gelas', 'Sudu'];
        nextHobby = 'Seni Hiasan Bento & Plating';
        break;

      case 'Tanaman Mini & Alam':
        title = 'Penanaman Semula Herba Dapur (Hydro-Jar)';
        desc =
            'Menanam daun bawang, pudina, atau selasih dalam balang kaca kitar semula.';
        materials = [
          'Balang kaca / botol terpakai',
          'Keratan herba dapur',
          'Air bersih'
        ];
        nextHobby = 'Terrarium Mini dalam Botol';
        break;

      case 'Teka-teki & Strategi':
        title = 'Penyelesaian Kiub Rubik & Teka-Teki Logik';
        desc =
            'Menguasai langkah algoritma lapisan pertama hingga selesai dengan pantas.';
        materials = ['Kiub Rubik / aplikasi teka-teki logik'];
        nextHobby = 'Catur Taktikal 10-Minit';
        break;

      case 'Fesyen & DIY Aksesori':
        title = 'Gelang Tali Simpulan & Pin Beg DIY';
        desc =
            'Menghasilkan aksesori peribadi menggunakan benang sulam, manik, atau kain perca.';
        materials = [
          'Benang / tali sedia ada',
          'Gunting',
          'Manik / butang lama'
        ];
        nextHobby = 'Upcycle Beg Tote Lukis Tangan';
        break;

      default:
        title = 'Hand Lettering & Kaligrafi Berus';
        desc =
            'Menulis petikan motivasi dengan variasi tekanan garisan tebal dan nipis.';
        materials = ['Pen berus / pen mata bulat', 'Kertas latihan'];
        nextHobby = 'Tipografi Poster Digital';
        break;
    }

    final difficulty = freeMinutes <= 15
        ? 'Mudah (Sesi Pantas)'
        : (freeMinutes <= 35 ? 'Sederhana' : 'Mendalam');
    final estCost = budget <= 0 ? 0.0 : (budget * 0.4).clamp(0.0, budget);

    return GeneratedHobbyResult(
      themeName: selectedTheme,
      hobbyTitle: title,
      description: desc,
      requiredMaterials: materials,
      difficultyLevel: difficulty,
      estimatedMinutes: freeMinutes,
      estimatedCost: estCost,
      nextHobbySuggestion: nextHobby,
    );
  }

  static List<Map<String, dynamic>> generateThreeTierChallenges({
    required int planId,
    required String hobbyTitle,
    required int baseMinutes,
  }) {
    final lowMin = baseMinutes < 15 ? 5 : 10;
    final midMin = baseMinutes < 25 ? 20 : 25;
    final highMin = baseMinutes < 40 ? 35 : 45;

    return [
      {
        'plan_id': planId,
        'difficulty_level': 'low',
        'title': 'Tahap Low: Langkah Mula $hobbyTitle',
        'instruction':
            'Sediakan bahan dan siapkan percubaan asas pertama dalam $lowMin minit tanpa risau kesempurnaan.',
        'estimated_minutes': lowMin,
        'is_completed': 0,
      },
      {
        'plan_id': planId,
        'difficulty_level': 'mid',
        'title': 'Tahap Mid: Variasi Teknik $hobbyTitle',
        'instruction':
            'Gabungkan sekurang-kurangnya dua teknik atau corak berbeza dalam sesi $midMin minit.',
        'estimated_minutes': midMin,
        'is_completed': 0,
      },
      {
        'plan_id': planId,
        'difficulty_level': 'high',
        'title': 'Tahap High: Karya Mini Lengkap $hobbyTitle',
        'instruction':
            'Hasilkan satu karya akhir yang kemas dan sedia dikongsi di Feed dalam masa $highMin minit.',
        'estimated_minutes': highMin,
        'is_completed': 0,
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
      return 'Teruskan ke tahap lebih mencabar atau cuba: $defaultNext';
    }
    if (enjoymentRating <= 2 || mood == 'Bosan' || mood == 'Sukar') {
      return 'Cuba hobi lebih santai dalam tema berbeza: Fotografi Cahaya Semula Jadi atau Origami Penanda Buku 3D';
    }
    return 'Cadangan seterusnya untuk anda: $defaultNext (berdasarkan minat dalam $currentTheme)';
  }
}
