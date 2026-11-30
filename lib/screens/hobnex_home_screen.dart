import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database/hobnex_firebase_service.dart';
import '../models/hobnex_models.dart';
import '../services/hobnex_agent_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/hobnex_themes.dart';

class HobnexHomeScreen extends StatefulWidget {
  final AppUser user;
  final String locale;
  final AppLocalizations localizations;
  final ValueChanged<String> onLocaleChanged;
  final ValueChanged<AppUser> onUserUpdated;
  final VoidCallback onLogout;

  const HobnexHomeScreen({
    super.key,
    required this.user,
    required this.locale,
    required this.localizations,
    required this.onLocaleChanged,
    required this.onUserUpdated,
    required this.onLogout,
  });

  @override
  State<HobnexHomeScreen> createState() => _HobnexHomeScreenState();
}

class _HobnexHomeScreenState extends State<HobnexHomeScreen> {
  final db = HobnexFirebaseService.instance;
  final picker = ImagePicker();

  // 0: Feed, 1: Mini Challenge, 2: Progress (Analytic), 3: Profile
  int _tabIndex = 0;
  bool _isGeneratingAI = false;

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
  String? _activePlanId;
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
    _selectedThemeKey = HobnexThemes.all.containsKey(widget.user.themeKey)
        ? widget.user.themeKey
        : 'floral_pink';
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    List<TrialPlanModel> plans = [];
    List<MiniChallengeModel> challenges = [];
    List<FeedPostModel> feed = [];
    Map<String, dynamic>? stats;

    try {
      plans = await db.getUserPlans(widget.user.uid);
    } catch (_) {}

    String? activeId = _activePlanId;
    if (activeId == null && plans.isNotEmpty) {
      activeId = plans.first.id;
    }

    if (activeId != null) {
      try {
        challenges = await db.getChallengesForPlan(activeId);
      } catch (_) {}
    }

    try {
      feed = await db.getAllFeedPosts();
    } catch (_) {}

    try {
      stats = await db.getUserAnalytics(widget.user.uid);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _plans = plans;
      _activePlanId = activeId;
      _challenges = challenges;
      _feedPosts = feed;
      _analytics = stats;
    });
  }

  Future<void> _generateAndSaveHobby({VoidCallback? onModalRefresh}) async {
    setState(() => _isGeneratingAI = true);
    onModalRefresh?.call();
    try {
      final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0.0;
      final minutes = int.tryParse(_minutesCtrl.text.trim()) ?? 20;
      final resources = _resourcesCtrl.text.trim();

      final pastFeedback = await db
          .getUserFeedbackHistory(widget.user.uid)
          .catchError((_) => <String>[]);

      final result = await HobnexAgentService.generateAgenticHobby(
        selectedTheme: _selectedHobbyTheme,
        budget: budget,
        freeMinutes: minutes,
        availableResources: resources,
        pastFeedbackHistory: pastFeedback,
      );

      final challengesToSave = result.customChallenges.isNotEmpty
          ? result.customChallenges
          : HobnexAgentService.generateThreeTierChallenges(
              hobbyTitle: result.hobbyTitle,
              baseMinutes: minutes,
            );

      final planId = await db.saveGeneratedPlanWithChallenges(
        uid: widget.user.uid,
        generated: result,
        budgetUsed: budget,
        availableResources: resources,
        challenges: challengesToSave,
      );

      if (!mounted) return;
      setState(() {
        _latestGenerated = result;
        _activePlanId = planId;
      });
      await _loadAllData();
      onModalRefresh?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menjana atau menyimpan cabaran: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingAI = false);
        onModalRefresh?.call();
      }
    }
  }

  // --- MODAL BUTANG '+' : TAMBAH / CUBA HOBI BAHARU ---
  void _openAddHobbyModal(HobnexThemeSpec theme) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.6,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              image: DecorationImage(
                image: AssetImage(theme.backgroundImage),
                fit: BoxFit.cover,
                opacity: 0.14,
                onError: (_, __) {},
              ),
            ),
            child: ListView(
              controller: scrollCtrl,
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: theme.cardTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.cardTint,
                      child: Icon(Icons.auto_awesome, color: theme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.localizations.generateTab,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.localizations.chooseOneTheme,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. 12 Tema Hobi (Box Scrollable Lembut)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: theme.cardTint,
                      width: 1.5,
                    ),
                  ),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: HobnexAgentService.twelveHobbyThemes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final item = HobnexAgentService.twelveHobbyThemes[idx];
                        final name = item['name']!;
                        final icon = item['icon']!;
                        final selected = _selectedHobbyTheme == name;

                        return InkWell(
                          onTap: () {
                            setState(() => _selectedHobbyTheme = name);
                            setModalState(() {});
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? theme.primary
                                  : theme.cardTint.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Text(icon,
                                    style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Input Bajet & Masa
                Text(
                  widget.localizations.enterBudgetTimeResources,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _softTextField(
                        controller: _budgetCtrl,
                        label: widget.localizations.budget,
                        theme: theme,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _softTextField(
                        controller: _minutesCtrl,
                        label: widget.localizations.freeTime,
                        theme: theme,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _softTextField(
                  controller: _resourcesCtrl,
                  label: 'Sumber Sedia Ada (cth: kertas warna, pensel)',
                  theme: theme,
                ),
                const SizedBox(height: 16),

                // Butang Jana AI (Kapsul)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primary,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: _isGeneratingAI
                        ? null
                        : () => _generateAndSaveHobby(
                              onModalRefresh: () => setModalState(() {}),
                            ),
                    icon: _isGeneratingAI
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _isGeneratingAI
                          ? 'Ejen AI sedang berfikir...'
                          : widget.localizations.generate,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                // Kad Hasil Janaan AI
                if (_latestGenerated != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.cardTint.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: theme.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.localizations.suitableHobby}: ${_latestGenerated!.hobbyTitle}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: theme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(_latestGenerated!.description),
                        const SizedBox(height: 6),
                        Text(
                          'Bahan: ${_latestGenerated!.requiredMaterials.join(", ")}',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tahap: ${_latestGenerated!.difficultyLevel} • ${_latestGenerated!.estimatedMinutes} minit',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.primary,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(
                                  () => _tabIndex = 1); // Ke Mini Challenge
                            },
                            icon: const Icon(Icons.flag_rounded, size: 18),
                            label: const Text('Mula Mini Challenges'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- SHEET SELESAI CABARAN + UPLOAD GAMBAR + MOOD FEEDBACK ---
  Future<void> _openCompleteAndFeedbackSheet(
    MiniChallengeModel challenge,
    TrialPlanModel activePlan,
    HobnexThemeSpec theme,
  ) async {
    int rating = challenge.enjoymentRating ?? 5;
    String mood = challenge.feedbackMood ?? 'Seronok';
    XFile? pickedPhoto;
    Uint8List? previewBytes;
    bool isUploading = false;
    final noteCtrl = TextEditingController(text: challenge.feedbackNote ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selesai & Maklum Balas: ${challenge.title}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: theme.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.cardTint,
                        foregroundColor: theme.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: isUploading
                          ? null
                          : () async {
                              final XFile? file = await picker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 45,
                                maxWidth: 800,
                              );
                              if (file != null) {
                                final bytes = await file.readAsBytes();
                                setSheet(() {
                                  pickedPhoto = file;
                                  previewBytes = bytes;
                                });
                              }
                            },
                      icon: const Icon(Icons.photo_camera_rounded),
                      label: const Text('Upload Gambar Hasil'),
                    ),
                    const SizedBox(width: 10),
                    if (previewBytes != null)
                      const Expanded(
                        child: Text(
                          'Gambar sedia dimuat naik',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
                if (previewBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.memory(
                      previewBytes!,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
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
                      selectedColor: theme.cardTint,
                      onSelected: (_) => setSheet(() => rating = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: mood,
                  decoration: InputDecoration(
                    labelText: '2. Maklum balas pengalaman anda',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Seronok', child: Text('Seronok')),
                    DropdownMenuItem(value: 'Biasa', child: Text('Biasa')),
                    DropdownMenuItem(value: 'Sukar', child: Text('Sukar')),
                    DropdownMenuItem(value: 'Bosan', child: Text('Bosan')),
                  ],
                  onChanged: (v) => setSheet(() => mood = v ?? 'Seronok'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: '3. Komen ringkas untuk Feed',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primary,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: isUploading
                        ? null
                        : () async {
                            setSheet(() => isUploading = true);
                            final nextHint = HobnexAgentService
                                .suggestNextHobbyAfterFeedback(
                              currentHobby: activePlan.hobbyTitle,
                              currentTheme: activePlan.themeName,
                              enjoymentRating: rating,
                              mood: mood,
                              defaultNext:
                                  _latestGenerated?.nextHobbySuggestion ??
                                      'Eksplorasi Tema Baharu',
                            );

                            await db.completeChallengeAndPublishFeed(
                              challengeId: challenge.id,
                              uid: widget.user.uid,
                              userName: widget.user.name,
                              hobbyTitle: activePlan.hobbyTitle,
                              challengeTitle: challenge.title,
                              difficultyLevel: challenge.difficultyLevel,
                              photoFile: pickedPhoto,
                              enjoymentRating: rating,
                              feedbackMood: mood,
                              feedbackNote: noteCtrl.text.trim(),
                              nextSuggestion: nextHint,
                            );

                            if (!mounted) return;
                            setState(() {
                              _latestNextHobbyHint = nextHint;
                              if (pickedPhoto != null) {
                                _tabIndex = 0; // Terus ke Feed
                              }
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                            await _loadAllData();
                          },
                    icon: isUploading
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      isUploading
                          ? 'Menyimpan ke Firebase...'
                          : 'Simpan & Kongsi ke Feed',
                    ),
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
      _buildFeedTab(theme), // 0: FEED
      _buildChallengesTab(theme), // 1: MINI CHALLENGE (Ikon Bendera)
      _buildAnalyticsTab(theme), // 2: PROGRESS (Analytic Dashboard)
      _buildSettingsTab(theme), // 3: PROFILE
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          image: DecorationImage(
            image: AssetImage(theme.backgroundImage),
            fit: BoxFit.cover,
            opacity: 0.16,
            onError: (_, __) {},
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: screens[_tabIndex],
        ),
      ),

      // BUTANG '+' DI TENGAH UNTUK TAMBAH / CUBA HOBI
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddHobbyModal(theme),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        child: const Icon(Icons.add_rounded, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // BOTTOM NAVIGATION BAR GAYA RUJUKAN
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        color: Colors.white,
        elevation: 12,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavDestination(
                icon: Icons.explore_rounded,
                label: widget.localizations.feedTab, // FEED
                index: 0,
                theme: theme,
              ),
              _buildNavDestination(
                icon: Icons.flag_rounded,
                label: widget.localizations.challengesTab, // MINI CHALLENGE
                index: 1,
                theme: theme,
              ),
              const SizedBox(width: 44), // Ruang butang '+'
              _buildNavDestination(
                icon: Icons.show_chart_rounded,
                label: 'Progress', // ANALYTIC DASHBOARD
                index: 2,
                theme: theme,
              ),
              _buildNavDestination(
                icon: Icons.person_outline_rounded,
                label: 'Profile', // PROFILE
                index: 3,
                theme: theme,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavDestination({
    required IconData icon,
    required String label,
    required int index,
    required HobnexThemeSpec theme,
  }) {
    final isSelected = _tabIndex == index;
    final color = isSelected ? theme.primary : Colors.grey.shade400;

    return InkWell(
      onTap: () => setState(() => _tabIndex = index),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 0: FEED (GAYA SKRIN KIRI DALAM RUJUKAN)
  // =========================================================================
  Widget _buildFeedTab(HobnexThemeSpec theme) {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
        children: [
          // Header Sapaan (Gaya "Good morning, Millie!")
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hai,',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      '${widget.user.name}!',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: theme.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.cardTint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(theme.icon, size: 16, color: theme.primary),
                    const SizedBox(width: 6),
                    Text(
                      theme.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Jom teroka kreativiti hari ini ✨',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 18),

          // Kad Gradient Besar (Gaya Kad Pink Utama dalam Rujukan)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.secondary, theme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hobby Spotlight',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Cuba hobi baharu dengan AI!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Ikut bajet, masa & barang di rumah.',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: () => _openAddHobbyModal(theme),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: theme.primary,
                          elevation: 0,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Cuba Hobi',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(theme.icon, color: Colors.white, size: 42),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Tajuk Feed Komuniti
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Community Feed',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => setState(() => _tabIndex = 1),
                child: Text(
                  'Cabaran Saya',
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_feedPosts.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.cardTint),
              ),
              child: const Text(
                'Belum ada gambar di Feed. Selesaikan mini challenge dan muat naik gambar hasil anda!',
                textAlign: TextAlign.center,
              ),
            )
          else
            ..._feedPosts.map((post) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.cardTint, width: 1.2),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: theme.cardTint,
                            foregroundColor: theme.primary,
                            child: Text(
                              post.userName.isNotEmpty
                                  ? post.userName[0].toUpperCase()
                                  : 'U',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${post.userName} • ${post.hobbyTitle}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${post.challengeTitle} (${post.difficultyLevel.toUpperCase()})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.cardTint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '${post.enjoymentRating}/5 ⭐',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: theme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (post.photoUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.memory(
                            base64Decode(post.photoUrl),
                            height: 210,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Maklum balas: ${post.feedbackMood}${post.feedbackNote.isNotEmpty ? " - ${post.feedbackNote}" : ""}',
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
            }),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 1: MINI CHALLENGE (GAYA SKRIN TENGAH "MY ROUTINE" DALAM RUJUKAN)
  // =========================================================================
  Widget _buildChallengesTab(HobnexThemeSpec theme) {
    if (_plans.isEmpty || _activePlanId == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flag_rounded, size: 54, color: theme.primary),
              const SizedBox(height: 12),
              Text(
                widget.localizations.noChallengesYet,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.primary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _openAddHobbyModal(theme),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Cuba Hobi Baharu'),
              ),
            ],
          ),
        ),
      );
    }

    final activePlan = _plans.firstWhere(
      (p) => p.id == _activePlanId,
      orElse: () => _plans.first,
    );
    final tierChallenges =
        _challenges.where((c) => c.difficultyLevel == _selectedTier).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        Row(
          children: [
            Icon(Icons.flag_rounded, color: theme.primary, size: 28),
            const SizedBox(width: 8),
            const Text(
              'Mini Challenges',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Dropdown Pelan Hobi Aktif (Bucu Bulat Lembut)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.cardTint, width: 1.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: activePlan.id,
              isExpanded: true,
              items: _plans
                  .map(
                    (p) => DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(
                        '${p.hobbyTitle} (${p.themeName})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) async {
                if (val == null) return;
                setState(() => _activePlanId = val);
                await _loadAllData();
              },
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Penapis Kapsul (Low | Mid | High) — Gaya Tab "Morning | Night"
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.cardTint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: ['low', 'mid', 'high'].map((tier) {
              final active = _selectedTier == tier;
              final label = tier[0].toUpperCase() + tier.substring(1);
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTier = tier),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.flag_rounded,
                          size: 16,
                          color: active ? theme.primary : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.w500,
                            color:
                                active ? theme.primary : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        if (_latestNextHobbyHint != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardTint.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_rounded, color: theme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cadangan Hobi Seterusnya',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _latestNextHobbyHint!,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Senarai Langkah Bernombor Pastel + Bulatan Semak
        ...List.generate(tierChallenges.length, (idx) {
          final ch = tierChallenges[idx];
          final hasPhoto = ch.photoUrl != null && ch.photoUrl!.isNotEmpty;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.cardTint, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Bulatan Nombor Pastel
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: theme.cardTint,
                      child: Text(
                        '${idx + 1}',
                        style: TextStyle(
                          color: theme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ch.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Anggaran masa: ${ch.estimatedMinutes} minit',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ch.enjoymentRating != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '${ch.enjoymentRating}/5 ⭐',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    // Butang Semak Bulat (Buka Sheet Selesai + Gambar)
                    GestureDetector(
                      onTap: () =>
                          _openCompleteAndFeedbackSheet(ch, activePlan, theme),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ch.isCompleted
                              ? theme.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: ch.isCompleted
                                ? theme.primary
                                : Colors.grey.shade300,
                            width: 2,
                          ),
                        ),
                        child: ch.isCompleted
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(ch.instruction, style: const TextStyle(fontSize: 13.5)),
                if (hasPhoto) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      base64Decode(ch.photoUrl!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.cardTint.withValues(alpha: 0.7),
                      foregroundColor: theme.primary,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () =>
                        _openCompleteAndFeedbackSheet(ch, activePlan, theme),
                    icon: const Icon(Icons.add_a_photo_rounded, size: 16),
                    label: Text(
                      ch.isCompleted
                          ? 'Kemaskini Gambar & Feedback'
                          : 'Habis Cabaran + Upload Gambar',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 8),
        // Butang Kapsul Bawah (Gaya "+ Add Product" dalam Rujukan)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.primary,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            onPressed: () => _openAddHobbyModal(theme),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Tambah / Cuba Hobi Baharu',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // TAB 2: PROGRESS / ANALYTIC DASHBOARD (GAYA SKRIN KANAN "MY PROGRESS")
  // =========================================================================
  Widget _buildAnalyticsTab(HobnexThemeSpec theme) {
    final data = _analytics;
    if (data == null) {
      return Center(child: CircularProgressIndicator(color: theme.primary));
    }

    final totalPlans = data['total_plans'] as int;
    final totalCh = data['total_challenges'] as int;
    final doneCh = data['done_challenges'] as int;
    final avgEnjoy = (data['avg_enjoyment'] as double).toStringAsFixed(1);
    final byLevel =
        (data['by_level'] as List<dynamic>).cast<Map<String, dynamic>>();
    final topThemes =
        (data['top_themes'] as List<dynamic>).cast<Map<String, dynamic>>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        const Text(
          'My Progress',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(
          'Analytic Dashboard perkembangan hobi anda ✨',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 18),

        // Kad Utama Skor Keseronokan (Gaya Kad "Skin Score 85" dalam Rujukan)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.cardTint.withValues(alpha: 0.65),
                theme.cardTint,
              ],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hobby Enjoyment Score',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    avgEnjoy,
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hebat! ⭐',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '$doneCh daripada $totalCh cabaran telah diselesaikan',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2 Kad KPI Ringkas
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                label: 'Pelan Hobi',
                value: '$totalPlans',
                icon: Icons.auto_awesome_rounded,
                theme: theme,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                label: 'Cabaran Siap',
                value: '$doneCh / $totalCh',
                icon: Icons.flag_rounded,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Pecahan Tahap Kesukaran
        const Text(
          'Pencapaian Mengikut Tahap Kesukaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (byLevel.isEmpty)
          const Text('Tiada data cabaran lagi.')
        else
          ...byLevel.map((row) {
            final lvl = (row['difficulty_level'] as String).toUpperCase();
            final total = (row['total'] as int?) ?? 0;
            final done = (row['done'] as int?) ?? 0;
            final progress = total == 0 ? 0.0 : done / total;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: theme.cardTint),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        lvl,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.primary,
                        ),
                      ),
                      Text(
                        '$done / $total selesai',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: theme.cardTint.withValues(alpha: 0.4),
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),

        // Tema Paling Kerap Dicuba
        const Text(
          'Tema Hobi Paling Kerap Dicuba',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (topThemes.isEmpty)
          const Text('Belum ada tema dicuba.')
        else
          ...topThemes.map(
            (t) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.cardTint),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.cardTint,
                    child: Icon(Icons.star_rounded,
                        color: theme.primary, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t['theme_name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${t['cnt']} pelan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _kpiCard({
    required String label,
    required String value,
    required IconData icon,
    required HobnexThemeSpec theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.cardTint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.cardTint,
            child: Icon(icon, size: 18, color: theme.primary),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.primary,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 3: PROFILE & SETTINGS (2 TEMA: PINK & BIRU SAHAJA)
  // =========================================================================
  Widget _buildSettingsTab(HobnexThemeSpec theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        Text(
          widget.localizations.settingsTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // Kad Profil Ringkas
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.cardTint),
          ),
          child: Column(
            children: [
              _softTextField(
                controller: _profileNameCtrl,
                label: 'Nama Pengguna',
                theme: theme,
              ),
              const SizedBox(height: 12),
              _softTextField(
                controller: _profileAgeCtrl,
                label: 'Umur',
                theme: theme,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Pilihan 2 Tema Sahaja (Floral Pink & Stars Blue)
        const Text(
          'Pilih Tema Aplikasi:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          children: HobnexThemes.all.values.map((preset) {
            final isSelected = _selectedThemeKey == preset.key;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedThemeKey = preset.key),
                child: Container(
                  margin: EdgeInsets.only(
                    right: preset.key == 'floral_pink' ? 6 : 0,
                    left: preset.key == 'stars_blue' ? 6 : 0,
                  ),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? preset.cardTint.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isSelected ? preset.primary : Colors.grey.shade200,
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: preset.primary,
                        foregroundColor: Colors.white,
                        child: Icon(preset.icon),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        preset.label,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? preset.primary : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preset.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        // Pilihan Bahasa
        Text(
          widget.localizations.chooseLanguage,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.cardTint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              _langPill(
                label: widget.localizations.bahasaMalaysia,
                code: 'ms',
                theme: theme,
              ),
              _langPill(
                label: widget.localizations.english,
                code: 'en',
                theme: theme,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Butang Simpan
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.primary,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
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
                uid: widget.user.uid,
                name: newName,
                age: newAge,
                themeKey: _selectedThemeKey,
                defaultBudget: newBudget,
                defaultMinutes: newMinutes,
              );

              final updated = await db.getUserProfile(widget.user.uid);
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
            icon: const Icon(Icons.save_rounded),
            label: const Text(
              'Simpan Perubahan Profil & Tema',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Butang Log Out
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              backgroundColor: Colors.white.withValues(alpha: 0.9),
              side: const BorderSide(color: Colors.redAccent),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              await db.logout();
              widget.onLogout();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log Out'),
          ),
        ),
      ],
    );
  }

  Widget _langPill({
    required String label,
    required String code,
    required HobnexThemeSpec theme,
  }) {
    final active = widget.locale == code;
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onLocaleChanged(code),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? theme.primary : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _softTextField({
    required TextEditingController controller,
    required String label,
    required HobnexThemeSpec theme,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: theme.cardTint, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: theme.primary, width: 1.8),
        ),
      ),
    );
  }
}
