import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database/hobnex_database.dart';
import '../models/hobnex_models.dart';
import '../services/hobnex_agent_service.dart';
import '../theme/hobnex_themes.dart';

class HobnexHomeScreen extends StatefulWidget {
  final AppUser user;
  final ValueChanged<AppUser> onUserUpdated;
  final VoidCallback onLogout;

  const HobnexHomeScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onLogout,
  });

  @override
  State<HobnexHomeScreen> createState() => _HobnexHomeScreenState();
}

class _HobnexHomeScreenState extends State<HobnexHomeScreen> {
  final db = HobnexDatabase.instance;
  final picker = ImagePicker();

  int _tabIndex = 0;

  // Input Jana Hobi
  String _selectedHobbyTheme =
      HobnexAgentService.twelveHobbyThemes.first['name']!;
  late TextEditingController _budgetCtrl;
  late TextEditingController _minutesCtrl;
  final _resourcesCtrl = TextEditingController(text: 'Kertas warna, pensel');
  GeneratedHobbyResult? _latestGenerated;
  String? _latestNextHobbyHint;

  // Cabaran & Pelan
  List<TrialPlanModel> _plans = [];
  int? _activePlanId;
  String _selectedTier = 'low';
  List<MiniChallengeModel> _challenges = [];

  // Feed & Analitik
  List<FeedPostModel> _feedPosts = [];
  Map<String, dynamic>? _analytics;

  // Settings Controllers
  late TextEditingController _profileNameCtrl;
  late TextEditingController _profileAgeCtrl;
  late String _selectedThemeKey;

  @override
  void initState() {
    super.initState();
    _budgetCtrl = TextEditingController(
      text: widget.user.defaultBudget.toStringAsFixed(0),
    );
    _minutesCtrl = TextEditingController(
      text: widget.user.defaultMinutes.toString(),
    );
    _profileNameCtrl = TextEditingController(text: widget.user.name);
    _profileAgeCtrl = TextEditingController(text: widget.user.age.toString());
    _selectedThemeKey = widget.user.themeKey;
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final plans = await db.getUserPlans(widget.user.id);
    int? activeId = _activePlanId;
    if (activeId == null && plans.isNotEmpty) {
      activeId = plans.first.id;
    }

    List<MiniChallengeModel> challenges = [];
    if (activeId != null) {
      challenges = await db.getChallengesForPlan(activeId);
    }

    final feed = await db.getAllFeedPosts();
    final stats = await db.getUserAnalytics(widget.user.id);

    if (!mounted) return;
    setState(() {
      _plans = plans;
      _activePlanId = activeId;
      _challenges = challenges;
      _feedPosts = feed;
      _analytics = stats;
    });
  }

  Future<void> _generateAndSaveHobby() async {
    final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0.0;
    final minutes = int.tryParse(_minutesCtrl.text.trim()) ?? 20;
    final resources = _resourcesCtrl.text.trim();

    final result = HobnexAgentService.generateHobbyRecommendation(
      selectedTheme: _selectedHobbyTheme,
      budget: budget,
      freeMinutes: minutes,
      availableResources: resources,
    );

    final planId = await db.saveGeneratedPlanWithChallenges(
      userId: widget.user.id,
      generated: result,
      budgetUsed: budget,
      availableResources: resources,
      challenges: HobnexAgentService.generateThreeTierChallenges(
        planId: 0,
        hobbyTitle: result.hobbyTitle,
        baseMinutes: minutes,
      ),
    );

    setState(() {
      _latestGenerated = result;
      _activePlanId = planId;
    });
    await _loadAllData();
  }

  Future<void> _openCompleteAndFeedbackSheet(
    MiniChallengeModel challenge,
    TrialPlanModel activePlan,
  ) async {
    int rating = challenge.enjoymentRating ?? 5;
    String mood = challenge.feedbackMood ?? 'Seronok';
    String? photoPath = challenge.photoPath;
    final noteCtrl = TextEditingController(text: challenge.feedbackNote ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selesai & Maklum Balas: ${challenge.title}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final XFile? file = await picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 80,
                        );
                        if (file != null) {
                          setSheet(() => photoPath = file.path);
                        }
                      },
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Upload Gambar Hasil'),
                    ),
                    const SizedBox(width: 10),
                    if (photoPath != null && photoPath!.isNotEmpty)
                      const Expanded(
                        child: Text(
                          'Gambar sedia dimuat naik ke Feed',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                if (photoPath != null &&
                    photoPath!.isNotEmpty &&
                    File(photoPath!).existsSync()) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(photoPath!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  '1. Tahap keseronokan anda (1 - 5):',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [1, 2, 3, 4, 5].map((s) {
                    return ChoiceChip(
                      label: Text('$s ⭐'),
                      selected: rating == s,
                      onSelected: (_) => setSheet(() => rating = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: mood,
                  decoration: const InputDecoration(
                    labelText: '2. Maklum balas pengalaman anda',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Seronok', child: Text('Seronok')),
                    DropdownMenuItem(value: 'Biasa', child: Text('Biasa')),
                    DropdownMenuItem(value: 'Sukar', child: Text('Sukar')),
                    DropdownMenuItem(value: 'Bosan', child: Text('Bosan')),
                  ],
                  onChanged: (v) => setSheet(() => mood = v ?? 'Seronok'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: '3. Komen ringkas untuk Feed',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final nextHint =
                          HobnexAgentService.suggestNextHobbyAfterFeedback(
                        currentHobby: activePlan.hobbyTitle,
                        currentTheme: activePlan.themeName,
                        enjoymentRating: rating,
                        mood: mood,
                        defaultNext: _latestGenerated?.nextHobbySuggestion ??
                            'Eksplorasi Tema Baharu',
                      );

                      await db.completeChallengeAndPublishFeed(
                        challengeId: challenge.id,
                        userId: widget.user.id,
                        userName: widget.user.name,
                        hobbyTitle: activePlan.hobbyTitle,
                        challengeTitle: challenge.title,
                        difficultyLevel: challenge.difficultyLevel,
                        photoPath: photoPath ?? '',
                        enjoymentRating: rating,
                        feedbackMood: mood,
                        feedbackNote: noteCtrl.text.trim(),
                        nextSuggestion: nextHint,
                      );

                      if (!mounted) return;
                      setState(() {
                        _latestNextHobbyHint = nextHint;
                        if (photoPath != null && photoPath!.isNotEmpty) {
                          _tabIndex = 2; // Terus tunjuk di Feed
                        }
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _loadAllData();
                    },
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Simpan & Kongsi ke Feed'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = HobnexThemes.byKey(_selectedThemeKey);

    final screens = [
      _buildGeneratorTab(theme),
      _buildChallengesTab(theme),
      _buildFeedTab(theme),
      _buildAnalyticsTab(theme),
      _buildSettingsTab(theme),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        title: Text('HobNex • Hai, ${widget.user.name}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(theme.icon, size: 16, color: theme.primary),
              label: Text(
                theme.label,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: screens[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.auto_fix_high), label: 'Jana Hobi'),
          NavigationDestination(icon: Icon(Icons.flag), label: 'Cabaran'),
          NavigationDestination(icon: Icon(Icons.photo_library), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Analitik'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  // --- TAB 1: 12 TEMA HOBI + INPUT + HASIL JANAAN ---
  Widget _buildGeneratorTab(HobnexThemeSpec theme) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          '1. Pilih 1 daripada 12 Tema Hobi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: HobnexAgentService.twelveHobbyThemes.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 1.35,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (ctx, idx) {
            final item = HobnexAgentService.twelveHobbyThemes[idx];
            final name = item['name']!;
            final icon = item['icon']!;
            final selected = _selectedHobbyTheme == name;

            return InkWell(
              onTap: () => setState(() => _selectedHobbyTheme = name),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected ? theme.primary : theme.cardTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? theme.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        const Text(
          '2. Masukkan Bajet, Masa Lapang & Sumber Sedia Ada',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Bajet (RM)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _minutesCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Masa Lapang (minit)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _resourcesCtrl,
          decoration: const InputDecoration(
            labelText: 'Sumber Sedia Ada (cth: kertas warna, cat air, telefon)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: theme.primary),
            onPressed: _generateAndSaveHobby,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Fikirkan Hobi & Jana 3 Mini Challenges'),
          ),
        ),
        if (_latestGenerated != null) ...[
          const SizedBox(height: 14),
          Card(
            color: theme.cardTint,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cadangan Hobi Sesuai: ${_latestGenerated!.hobbyTitle}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Penerangan: ${_latestGenerated!.description}'),
                  const SizedBox(height: 6),
                  Text(
                    'Bahan Diperlukan: ${_latestGenerated!.requiredMaterials.join(", ")}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tahap Kesukaran: ${_latestGenerated!.difficultyLevel} | Anggaran Masa: ${_latestGenerated!.estimatedMinutes} minit',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.secondary,
                    ),
                    onPressed: () => setState(() => _tabIndex = 1),
                    child: const Text('Lihat 3 Tahap Mini Challenges'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // --- TAB 2: 3 TAHAP MINI CHALLENGES (LOW, MID, HIGH) + UPLOAD GAMBAR ---
  Widget _buildChallengesTab(HobnexThemeSpec theme) {
    if (_plans.isEmpty || _activePlanId == null) {
      return const Center(
        child: Text('Sila jana hobi dahulu pada tab Jana Hobi.'),
      );
    }

    final activePlan = _plans.firstWhere(
      (p) => p.id == _activePlanId,
      orElse: () => _plans.first,
    );
    final tierChallenges =
        _challenges.where((c) => c.difficultyLevel == _selectedTier).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        DropdownButtonFormField<int>(
          initialValue: activePlan.id,
          decoration: const InputDecoration(
            labelText: 'Pelan Hobi Aktif',
            border: OutlineInputBorder(),
          ),
          items: _plans
              .map(
                (p) => DropdownMenuItem<int>(
                  value: p.id,
                  child: Text('${p.hobbyTitle} (${p.themeName})'),
                ),
              )
              .toList(),
          onChanged: (val) async {
            if (val == null) return;
            setState(() => _activePlanId = val);
            await _loadAllData();
          },
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'low', label: Text('Low')),
            ButtonSegment(value: 'mid', label: Text('Mid')),
            ButtonSegment(value: 'high', label: Text('High')),
          ],
          selected: {_selectedTier},
          onSelectionChanged: (set) =>
              setState(() => _selectedTier = set.first),
        ),
        const SizedBox(height: 12),
        if (_latestNextHobbyHint != null)
          Card(
            color: theme.cardTint,
            child: ListTile(
              leading: Icon(Icons.lightbulb, color: theme.primary),
              title: const Text(
                'Cadangan Hobi Seterusnya',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(_latestNextHobbyHint!),
            ),
          ),
        ...tierChallenges.map((ch) {
          final hasPhoto = ch.photoPath != null &&
              ch.photoPath!.isNotEmpty &&
              File(ch.photoPath!).existsSync();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        ch.isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: ch.isCompleted ? theme.secondary : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ch.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (ch.enjoymentRating != null)
                        Text('${ch.enjoymentRating}/5 ⭐'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(ch.instruction),
                  const SizedBox(height: 4),
                  Text('Anggaran masa: ${ch.estimatedMinutes} minit'),
                  if (hasPhoto) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(ch.photoPath!),
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                      ),
                      onPressed: () =>
                          _openCompleteAndFeedbackSheet(ch, activePlan),
                      icon: const Icon(Icons.add_a_photo, size: 18),
                      label: Text(
                        ch.isCompleted
                            ? 'Kemaskini Gambar & Feedback'
                            : 'Habis Cabaran + Upload Gambar',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // --- TAB 3: FEED GAMBAR YANG DIUPLOAD USER ---
  Widget _buildFeedTab(HobnexThemeSpec theme) {
    if (_feedPosts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Belum ada gambar di Feed. Selesaikan mini challenge dan muat naik gambar hasil anda!',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _feedPosts.length,
      itemBuilder: (ctx, idx) {
        final post = _feedPosts[idx];
        final exists =
            post.photoPath.isNotEmpty && File(post.photoPath).existsSync();

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.primary,
                  foregroundColor: Colors.white,
                  child: Text(post.userName.isNotEmpty
                      ? post.userName[0].toUpperCase()
                      : 'U'),
                ),
                title: Text(
                  '${post.userName} • ${post.hobbyTitle}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${post.challengeTitle} (${post.difficultyLevel.toUpperCase()})',
                ),
                trailing: Chip(label: Text('${post.enjoymentRating}/5 ⭐')),
              ),
              if (exists)
                Image.file(
                  File(post.photoPath),
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Maklum balas: ${post.feedbackMood} ${post.feedbackNote.isNotEmpty ? "- ${post.feedbackNote}" : ""}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    if (post.nextSuggestion.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Syor Seterusnya: ${post.nextSuggestion}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- TAB 4: ANALYTICAL DASHBOARD ---
  Widget _buildAnalyticsTab(HobnexThemeSpec theme) {
    final data = _analytics;
    if (data == null) return const Center(child: CircularProgressIndicator());

    final totalPlans = data['total_plans'] as int;
    final totalCh = data['total_challenges'] as int;
    final doneCh = data['done_challenges'] as int;
    final avgEnjoy = (data['avg_enjoyment'] as double).toStringAsFixed(1);
    final byLevel =
        (data['by_level'] as List<dynamic>).cast<Map<String, dynamic>>();
    final topThemes =
        (data['top_themes'] as List<dynamic>).cast<Map<String, dynamic>>();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'Analytical Dashboard',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _kpiBox('Pelan Hobi', '$totalPlans', theme.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child:
                  _kpiBox('Cabaran Siap', '$doneCh/$totalCh', theme.secondary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _kpiBox('Keseronokan', '$avgEnjoy ⭐', theme.primary),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Pencapaian Mengikut Tahap Kesukaran',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (byLevel.isEmpty)
          const Text('Tiada data cabaran lagi.')
        else
          ...byLevel.map((row) {
            final lvl = (row['difficulty_level'] as String).toUpperCase();
            final total = (row['total'] as int?) ?? 0;
            final done = (row['done'] as int?) ?? 0;
            final progress = total == 0 ? 0.0 : done / total;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$lvl: $done daripada $total selesai'),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: theme.primary,
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 14),
        const Text(
          'Tema Hobi Paling Kerap Dicuba',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (topThemes.isEmpty)
          const Text('Belum ada tema dicuba.')
        else
          ...topThemes.map(
            (t) => Card(
              child: ListTile(
                leading: Icon(Icons.star, color: theme.secondary),
                title: Text(t['theme_name'] as String),
                trailing: Text('${t['cnt']} pelan'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _kpiBox(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // --- TAB 5: SETTINGS (UBAH PROFIL, 3 TEMA & LOG OUT) ---
  Widget _buildSettingsTab(HobnexThemeSpec theme) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'Tetapan Profil & Tema',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _profileNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Pengguna',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _profileAgeCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Umur',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Pilih Tema Aplikasi:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        RadioGroup<String>(
          groupValue: _selectedThemeKey,
          onChanged: (val) {
            if (val == null) return;
            setState(() => _selectedThemeKey = val);
          },
          child: Column(
            children: HobnexThemes.all.values.map((preset) {
              return Card(
                color: _selectedThemeKey == preset.key ? preset.cardTint : null,
                child: RadioListTile<String>(
                  value: preset.key,
                  activeColor: preset.primary,
                  secondary: CircleAvatar(
                    backgroundColor: preset.primary,
                    foregroundColor: Colors.white,
                    child: Icon(preset.icon),
                  ),
                  title: Text(preset.label),
                  subtitle: Text(preset.subtitle),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: theme.primary),
            onPressed: () async {
              final newName = _profileNameCtrl.text.trim().isEmpty
                  ? widget.user.name
                  : _profileNameCtrl.text.trim();
              final newAge =
                  int.tryParse(_profileAgeCtrl.text.trim()) ?? widget.user.age;
              final newBudget = double.tryParse(_budgetCtrl.text.trim()) ??
                  widget.user.defaultBudget;
              final newMinutes = int.tryParse(_minutesCtrl.text.trim()) ??
                  widget.user.defaultMinutes;

              await db.updateProfileAndTheme(
                userId: widget.user.id,
                name: newName,
                age: newAge,
                themeKey: _selectedThemeKey,
                defaultBudget: newBudget,
                defaultMinutes: newMinutes,
              );

              final updated = await db.getUserById(widget.user.id);
              if (updated != null) {
                widget.onUserUpdated(updated);
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profil & tema berjaya dikemaskini!'),
                ),
              );
            },
            icon: const Icon(Icons.save),
            label: const Text('Simpan Perubahan Profil & Tema'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              await db.logoutAll();
              widget.onLogout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
          ),
        ),
      ],
    );
  }
}
