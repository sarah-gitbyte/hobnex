import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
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
  final TextEditingController _budgetCtrl = TextEditingController();
  final TextEditingController _minutesCtrl = TextEditingController();
  final TextEditingController _resourcesCtrl = TextEditingController();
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

  AppLocalizations get l10n => widget.localizations;

  @override
  void initState() {
    super.initState();
    _profileNameCtrl = TextEditingController(text: widget.user.name);
    _profileAgeCtrl = TextEditingController(text: widget.user.age.toString());
    _selectedThemeKey = HobnexThemes.all.containsKey(widget.user.themeKey)
        ? widget.user.themeKey
        : 'floral_pink';
    _loadAllData();
  }

  @override
  void dispose() {
    _budgetCtrl.dispose();
    _minutesCtrl.dispose();
    _resourcesCtrl.dispose();
    _profileNameCtrl.dispose();
    _profileAgeCtrl.dispose();
    super.dispose();
  }

  Uint8List? _safeDecodeBase64(String raw) {
    try {
      final cleaned = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(cleaned.replaceAll(RegExp(r'\s+'), ''));
    } catch (_) {
      return null;
    }
  }

  Widget _buildHobnexLogoBadge(
    HobnexThemeSpec theme, {
    double size = 48,
    double padding = 4,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: theme.cardTint, width: 2),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Image.asset(
          'assets/images/hobnex_logo.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            theme.icon,
            color: theme.primary,
            size: size * 0.52,
          ),
        ),
      ),
    );
  }

  List<MiniChallengeModel> _mapRawChallengesToModels({
    required String planId,
    required String hobbyTitle,
    required int fallbackMinutes,
    required List<Map<String, dynamic>> rawChallenges,
  }) {
    final sourceList = rawChallenges.isNotEmpty
        ? rawChallenges
        : HobnexAgentService.generateThreeTierChallenges(
            hobbyTitle: hobbyTitle,
            baseMinutes: fallbackMinutes,
            locale: widget.locale,
          );

    return List.generate(sourceList.length, (index) {
      final item = sourceList[index];
      final rawLvl =
          (item['difficulty_level']?.toString().toLowerCase().trim() ?? 'low');
      final normalizedLvl =
          (rawLvl == 'low' || rawLvl == 'mid' || rawLvl == 'high')
              ? rawLvl
              : (index < 2 ? 'low' : (index < 4 ? 'mid' : 'high'));

      return MiniChallengeModel(
        id: '${planId}_ch_$index',
        planId: planId,
        difficultyLevel: normalizedLvl,
        title: item['title']?.toString() ??
            l10n.tr('Cabaran Kreatif ${index + 1}',
                'Creative Challenge ${index + 1}'),
        instruction: item['instruction']?.toString() ??
            l10n.tr('Laksanakan langkah kreativiti untuk $hobbyTitle.',
                'Complete the creative step for $hobbyTitle.'),
        estimatedMinutes:
            int.tryParse(item['estimated_minutes']?.toString() ?? '') ??
                fallbackMinutes,
        isCompleted: false,
      );
    });
  }

  Future<void> _loadAllData() async {
    List<TrialPlanModel> remotePlans = [];
    List<MiniChallengeModel> remoteChallenges = [];
    List<FeedPostModel> feed = [];
    Map<String, dynamic>? stats;

    try {
      remotePlans = await db.getUserPlans(widget.user.uid);
    } catch (_) {}

    final mergedPlans = <TrialPlanModel>[
      ..._plans.where(
          (localP) => !remotePlans.any((remoteP) => remoteP.id == localP.id)),
      ...remotePlans,
    ];

    String? activeId = _activePlanId;
    if (activeId == null && mergedPlans.isNotEmpty) {
      activeId = mergedPlans.first.id;
    }

    if (activeId != null) {
      try {
        remoteChallenges = await db.getChallengesForPlan(activeId);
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
      if (mergedPlans.isNotEmpty) {
        _plans = mergedPlans;
      }
      _activePlanId = activeId ?? _activePlanId;

      if (remoteChallenges.isNotEmpty) {
        _challenges = remoteChallenges;
      } else if (_activePlanId != null) {
        final existingForActive =
            _challenges.where((c) => c.planId == _activePlanId).toList();
        if (existingForActive.isNotEmpty) {
          _challenges = existingForActive;
        } else if (_plans.isNotEmpty) {
          final currentPlan = _plans.firstWhere(
            (p) => p.id == _activePlanId,
            orElse: () => _plans.first,
          );
          _challenges = _mapRawChallengesToModels(
            planId: currentPlan.id,
            hobbyTitle: currentPlan.hobbyTitle,
            fallbackMinutes: 25,
            rawChallenges: const [],
          );
        }
      }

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
        locale: widget.locale,
      );

      final challengesToSave = result.customChallenges.isNotEmpty
          ? result.customChallenges
          : HobnexAgentService.generateThreeTierChallenges(
              hobbyTitle: result.hobbyTitle,
              baseMinutes: minutes,
              locale: widget.locale,
            );

      String planId = 'local_plan_${DateTime.now().millisecondsSinceEpoch}';
      try {
        final savedId = await db.saveGeneratedPlanWithChallenges(
          uid: widget.user.uid,
          generated: result,
          budgetUsed: budget,
          availableResources: resources,
          challenges: challengesToSave,
        );
        if (savedId.isNotEmpty) {
          planId = savedId;
        }
      } catch (e) {
        debugPrint('⚠️ Simpan pelan dalam memori tempatan: $e');
      }

      final newPlan = TrialPlanModel(
        id: planId,
        userId: widget.user.uid,
        themeName: result.themeName,
        hobbyTitle: result.hobbyTitle,
        description: result.description,
        materialsText: result.requiredMaterials.join(', '),
        difficultyLabel: result.difficultyLevel,
        estimatedMinutes: result.estimatedMinutes,
        budgetUsed: budget,
        availableResources: resources,
        status: 'active',
        createdAt: DateTime.now().toIso8601String(),
      );

      final immediateChallenges = _mapRawChallengesToModels(
        planId: planId,
        hobbyTitle: result.hobbyTitle,
        fallbackMinutes: minutes,
        rawChallenges: challengesToSave,
      );

      if (!mounted) return;
      setState(() {
        _latestGenerated = result;
        _activePlanId = planId;
        _plans = [
          newPlan,
          ..._plans.where((p) => p.id != planId),
        ];
        _challenges = immediateChallenges;
        _selectedTier = 'low';
      });

      await _loadAllData();
      onModalRefresh?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.tr('Gagal menjana atau menyimpan cabaran: $e',
                'Failed to generate or save challenges: $e'),
          ),
        ),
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
      backgroundColor: theme.surfaceTint,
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
              color: theme.surfaceTint,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              image: DecorationImage(
                image: AssetImage(theme.backgroundImage),
                fit: BoxFit.cover,
                opacity: 0.22,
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
                    _buildHobnexLogoBadge(theme, size: 44, padding: 4),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.generateTab,
                            style: theme.headingStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: theme.inkColor,
                            ),
                          ),
                          Text(
                            l10n.chooseOneTheme,
                            style: TextStyle(
                              fontSize: 12.5,
                              letterSpacing: 0.15,
                              color: theme.inkColor.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded, color: theme.inkColor),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. 12 Tema Hobi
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
                        final baseName = item['name']!;
                        final displayName = l10n.isEnglish
                            ? (item['en'] ?? baseName)
                            : baseName;
                        final icon = item['icon']!;
                        final selected = _selectedHobbyTheme == baseName;

                        return InkWell(
                          onTap: () {
                            setState(() => _selectedHobbyTheme = baseName);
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
                                  : theme.cardTint.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Text(icon,
                                    style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    displayName,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                      color: selected
                                          ? Colors.white
                                          : theme.inkColor,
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
                  l10n.enterBudgetTimeResources,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: theme.inkColor,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _softTextField(
                        controller: _budgetCtrl,
                        label: l10n.budget,
                        theme: theme,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _softTextField(
                        controller: _minutesCtrl,
                        label: l10n.freeTime,
                        theme: theme,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _softTextField(
                  controller: _resourcesCtrl,
                  label: l10n.tr('Sumber Sedia Ada', 'Available Resources'),
                  theme: theme,
                ),
                const SizedBox(height: 16),

                // Butang Jana AI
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
                          ? l10n.tr('Ejen AI sedang berfikir...',
                              'AI Agent is thinking...')
                          : l10n.generate,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),

                // Kad Hasil Janaan AI
                if (_latestGenerated != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: theme.primary.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l10n.suitableHobby}: ${_latestGenerated!.hobbyTitle}',
                          style: theme.headingStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _latestGenerated!.description,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            letterSpacing: 0.15,
                            color: theme.inkColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.materials}: ${_latestGenerated!.requiredMaterials.join(", ")}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: theme.inkColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${l10n.difficulty}: ${_latestGenerated!.difficultyLevel} • ${_latestGenerated!.estimatedMinutes} ${l10n.tr('minit', 'mins')}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: theme.inkColor,
                          ),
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
                              setState(() => _tabIndex = 1);
                            },
                            icon: const Icon(Icons.flag_rounded, size: 18),
                            label: Text(
                              l10n.tr('Mula Mini Challenges',
                                  'Start Mini Challenges'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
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

  // --- SHEET SELESAI CABARAN + UPLOAD GAMBAR (GALERI, FAIL & KAMERA) ---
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
    String? uploadStatus;
    final noteCtrl = TextEditingController(text: challenge.feedbackNote ?? '');

    Future<Uint8List?> compressImageBytes(Uint8List rawBytes) async {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          rawBytes,
          minWidth: 420,
          minHeight: 420,
          quality: 25,
          format: CompressFormat.jpeg,
        );
        return compressed.isNotEmpty ? compressed : rawBytes;
      } catch (_) {
        return rawBytes;
      }
    }

    Future<void> pickFromGalleryOrFile(StateSetter setSheet) async {
      try {
        setSheet(() => uploadStatus =
            l10n.tr('Membuka galeri...', 'Opening gallery...'));
        Uint8List? rawBytes;
        String fileName = 'hobby_${DateTime.now().millisecondsSinceEpoch}.jpg';

        final XFile? file = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 25,
          maxWidth: 420,
        );
        if (file != null) {
          rawBytes = await file.readAsBytes();
          fileName = file.name;
        }

        if (rawBytes == null || rawBytes.isEmpty) {
          setSheet(() => uploadStatus = l10n.tr(
              'Membuka pemilih fail imej...', 'Opening image file picker...'));
          final picked = await FilePicker.pickFiles(
            type: FileType.image,
            compressionQuality: 25,
          );
          if (picked.isNotEmpty) {
            final pf = picked.first;
            fileName = pf.name;
            rawBytes = await pf.readAsBytes();
          }
        }

        if (rawBytes == null || rawBytes.isEmpty) {
          setSheet(() => uploadStatus =
              l10n.tr('Tiada gambar dipilih.', 'No image selected.'));
          return;
        }

        final compressed = await compressImageBytes(rawBytes);
        if (compressed == null || compressed.isEmpty) {
          setSheet(() => uploadStatus = l10n.tr(
              'Gagal memampatkan gambar.', 'Failed to compress image.'));
          return;
        }

        setSheet(() {
          previewBytes = compressed;
          pickedPhoto = XFile.fromData(
            compressed,
            name: fileName,
            mimeType: 'image/jpeg',
          );
          uploadStatus = l10n.tr(
              'Gambar sedia (${(compressed.length / 1024).toStringAsFixed(0)} KB)',
              'Image ready (${(compressed.length / 1024).toStringAsFixed(0)} KB)');
        });
      } catch (e) {
        setSheet(() => uploadStatus =
            l10n.tr('Ralat pilih gambar: $e', 'Image selection error: $e'));
      }
    }

    Future<void> pickFromCamera(StateSetter setSheet) async {
      try {
        setSheet(() =>
            uploadStatus = l10n.tr('Membuka kamera...', 'Opening camera...'));
        final XFile? file = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 25,
          maxWidth: 420,
        );
        if (file == null) {
          setSheet(() => uploadStatus = l10n.tr(
              'Pengambilan kamera dibatalkan.', 'Camera capture cancelled.'));
          return;
        }
        final rawBytes = await file.readAsBytes();
        if (rawBytes.isEmpty) {
          setSheet(() => uploadStatus =
              l10n.tr('Gambar kamera kosong.', 'Camera image is empty.'));
          return;
        }
        final compressed = await compressImageBytes(rawBytes);
        if (compressed == null || compressed.isEmpty) {
          setSheet(() => uploadStatus = l10n.tr(
              'Gagal memampatkan gambar kamera.',
              'Failed to compress camera image.'));
          return;
        }
        setSheet(() {
          previewBytes = compressed;
          pickedPhoto = XFile.fromData(
            compressed,
            name: file.name,
            mimeType: 'image/jpeg',
          );
          uploadStatus = l10n.tr(
              'Gambar kamera sedia (${(compressed.length / 1024).toStringAsFixed(0)} KB)',
              'Camera image ready (${(compressed.length / 1024).toStringAsFixed(0)} KB)');
        });
      } catch (e) {
        setSheet(() =>
            uploadStatus = l10n.tr('Ralat kamera: $e', 'Camera error: $e'));
      }
    }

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
                  l10n.tr('Selesaikan Cabaran', 'Complete Challenge'),
                  style: theme.headingStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  challenge.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: theme.inkColor,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.cardTint,
                        foregroundColor: theme.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: isUploading
                          ? null
                          : () => pickFromGalleryOrFile(setSheet),
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: Text(
                        l10n.tr('Galeri', 'Gallery'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.cardTint,
                        foregroundColor: theme.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed:
                          isUploading ? null : () => pickFromCamera(setSheet),
                      icon: const Icon(Icons.photo_camera_rounded, size: 18),
                      label: Text(
                        l10n.tr('Kamera', 'Camera'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (uploadStatus != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    uploadStatus!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.primary,
                    ),
                  ),
                ],
                if (previewBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.memory(
                      previewBytes!,
                      height: 165,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  l10n.tr('1. Tahap keseronokan anda (1 - 5):',
                      '1. Your enjoyment rating (1 - 5):'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: theme.inkColor,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [1, 2, 3, 4, 5].map((s) {
                    return ChoiceChip(
                      label: Text(
                        '$s ⭐',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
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
                    labelText: l10n.tr('2. Maklum balas pengalaman anda',
                        '2. Your experience feedback'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'Seronok',
                        child: Text(l10n.tr('Seronok', 'Fun'))),
                    DropdownMenuItem(
                        value: 'Biasa', child: Text(l10n.tr('Biasa', 'Okay'))),
                    DropdownMenuItem(
                        value: 'Sukar', child: Text(l10n.tr('Sukar', 'Hard'))),
                    DropdownMenuItem(
                        value: 'Bosan',
                        child: Text(l10n.tr('Bosan', 'Boring'))),
                  ],
                  onChanged: (v) => setSheet(() => mood = v ?? 'Seronok'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('3. Komen ringkas untuk Feed',
                        '3. Short comment for Feed'),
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
                            try {
                              final nextHint = HobnexAgentService
                                  .suggestNextHobbyAfterFeedback(
                                currentHobby: activePlan.hobbyTitle,
                                currentTheme: activePlan.themeName,
                                enjoymentRating: rating,
                                mood: mood,
                                defaultNext:
                                    _latestGenerated?.nextHobbySuggestion ??
                                        l10n.tr('Eksplorasi Tema Baharu',
                                            'Explore New Theme'),
                                locale: widget.locale,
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
                                  _tabIndex = 0;
                                }
                              });
                              if (ctx.mounted) Navigator.pop(ctx);
                              await _loadAllData();
                            } catch (e) {
                              setSheet(() {
                                isUploading = false;
                                uploadStatus = l10n.tr(
                                    'Ralat simpan: $e', 'Save error: $e');
                              });
                            }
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
                          ? l10n.tr('Menyimpan...', 'Saving...')
                          : l10n.saveShare,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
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
      _buildChallengesTab(theme), // 1: MINI CHALLENGE
      _buildAnalyticsTab(theme), // 2: PROGRESS
      _buildSettingsTab(theme), // 3: PROFILE
    ];

    return Scaffold(
      backgroundColor: theme.surfaceTint,
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(
          color: theme.surfaceTint,
          image: DecorationImage(
            image: AssetImage(theme.backgroundImage),
            fit: BoxFit.cover,
            opacity: 0.24,
            onError: (_, __) {},
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: screens[_tabIndex],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddHobbyModal(theme),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        child: const Icon(Icons.add_rounded, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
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
                label: l10n.feedTab,
                index: 0,
                theme: theme,
              ),
              _buildNavDestination(
                icon: Icons.flag_rounded,
                label: l10n.challengesTab,
                index: 1,
                theme: theme,
              ),
              const SizedBox(width: 44),
              _buildNavDestination(
                icon: Icons.show_chart_rounded,
                label: l10n.tr('Progress', 'Progress'),
                index: 2,
                theme: theme,
              ),
              _buildNavDestination(
                icon: Icons.person_outline_rounded,
                label: l10n.tr('Profil', 'Profile'),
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
                fontSize: 11.5,
                letterSpacing: 0.2,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 0: FEED
  // =========================================================================
  Widget _buildFeedTab(HobnexThemeSpec theme) {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildHobnexLogoBadge(theme, size: 50, padding: 4),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.hello},',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: theme.inkColor,
                      ),
                    ),
                    Text(
                      '${widget.user.name}!',
                      style: theme.headingStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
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
                  color: theme.cardTint.withValues(alpha: 0.8),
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
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: theme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.tr('Jom teroka kreativiti hari ini ✨',
                'Let\'s explore creativity today ✨'),
            style: TextStyle(
              fontSize: 13.5,
              letterSpacing: 0.15,
              color: theme.inkColor.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),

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
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tr('Cuba hobi baharu dengan AI!',
                            'Try a new hobby with AI!'),
                        style: theme.headingStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.tr('Ikut bajet, masa & barang di rumah.',
                            'Tailored to your budget, time & home items.'),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12.5),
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.tr('Cuba Hobi', 'Try a Hobby'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, size: 16),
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

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.feedTitle,
                style: theme.headingStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: theme.inkColor,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _tabIndex = 1),
                child: Text(
                  l10n.tr('Cabaran Saya', 'My Challenges'),
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.w700,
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
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.cardTint),
              ),
              child: Text(
                l10n.tr(
                    'Belum ada gambar di Feed. Selesaikan mini challenge dan muat naik gambar hasil anda!',
                    'No images in Feed yet. Complete a mini challenge and upload your result photo!'),
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.4, color: theme.inkColor),
              ),
            )
          else
            ..._feedPosts.map((post) {
              final imgBytes = post.photoUrl.isNotEmpty
                  ? _safeDecodeBase64(post.photoUrl)
                  : null;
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
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${post.userName} • ${post.hobbyTitle}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: theme.inkColor,
                                  ),
                                ),
                                Text(
                                  '${post.challengeTitle} (${post.difficultyLevel.toUpperCase()})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        theme.inkColor.withValues(alpha: 0.65),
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
                                fontWeight: FontWeight.w800,
                                color: theme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (imgBytes != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.memory(
                            imgBytes,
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
                            '${l10n.tr('Maklum balas', 'Feedback')}: ${post.feedbackMood}${post.feedbackNote.isNotEmpty ? " - ${post.feedbackNote}" : ""}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: theme.inkColor,
                            ),
                          ),
                          if (post.nextSuggestion.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${l10n.tr('Syor Seterusnya', 'Next Suggestion')}: ${post.nextSuggestion}',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.primary,
                                fontWeight: FontWeight.w700,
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
  // TAB 1: MINI CHALLENGE
  // =========================================================================
  Widget _buildChallengesTab(HobnexThemeSpec theme) {
    if ((_plans.isEmpty || _activePlanId == null) && _latestGenerated != null) {
      final fallbackId = 'active_${DateTime.now().millisecondsSinceEpoch}';
      final gen = _latestGenerated!;
      _activePlanId = fallbackId;
      _plans = [
        TrialPlanModel(
          id: fallbackId,
          userId: widget.user.uid,
          themeName: gen.themeName,
          hobbyTitle: gen.hobbyTitle,
          description: gen.description,
          materialsText: gen.requiredMaterials.join(', '),
          difficultyLabel: gen.difficultyLevel,
          estimatedMinutes: gen.estimatedMinutes,
          budgetUsed: gen.estimatedCost,
          availableResources: gen.requiredMaterials.join(', '),
          status: 'active',
          createdAt: DateTime.now().toIso8601String(),
        ),
      ];
      _challenges = _mapRawChallengesToModels(
        planId: fallbackId,
        hobbyTitle: gen.hobbyTitle,
        fallbackMinutes: gen.estimatedMinutes,
        rawChallenges: gen.customChallenges,
      );
    }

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
                l10n.noChallengesYet,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.inkColor,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.primary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _openAddHobbyModal(theme),
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  l10n.tr('Cuba Hobi Baharu', 'Try New Hobby'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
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

    if (_challenges.isEmpty) {
      _challenges = _mapRawChallengesToModels(
        planId: activePlan.id,
        hobbyTitle: activePlan.hobbyTitle,
        fallbackMinutes: 25,
        rawChallenges: _latestGenerated?.customChallenges ?? const [],
      );
    }

    final tierChallenges = _challenges
        .where((c) => c.difficultyLevel.toLowerCase().trim() == _selectedTier)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        Row(
          children: [
            Icon(Icons.flag_rounded, color: theme.primary, size: 28),
            const SizedBox(width: 8),
            Text(
              'Mini Challenges',
              style: theme.headingStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: theme.inkColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Dropdown Pelan Hobi Aktif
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
                        '${p.hobbyTitle} (${HobnexAgentService.localizeThemeName(p.themeName, widget.locale)})',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: theme.inkColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) async {
                if (val == null) return;
                setState(() {
                  _activePlanId = val;
                  _challenges = [];
                });
                await _loadAllData();
              },
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Penapis Kapsul (Low | Mid | High)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.cardTint.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: ['low', 'mid', 'high'].map((tier) {
              final active = _selectedTier == tier;
              final label = tier == 'low'
                  ? l10n.low
                  : (tier == 'mid' ? l10n.mid : l10n.high);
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
                                active ? FontWeight.w800 : FontWeight.w600,
                            letterSpacing: 0.2,
                            color: active
                                ? theme.primary
                                : theme.inkColor.withValues(alpha: 0.7),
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
              color: theme.cardTint.withValues(alpha: 0.85),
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
                      Text(
                        l10n.tr('Cadangan Hobi Seterusnya',
                            'Next Hobby Suggestion'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: theme.inkColor,
                        ),
                      ),
                      Text(
                        _latestNextHobbyHint!,
                        style: TextStyle(fontSize: 12.5, color: theme.inkColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        if (tierChallenges.isEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: theme.cardTint),
            ),
            child: Text(
              l10n.tr(
                  'Tiada cabaran untuk tahap ini. Cuba tukar ke tahap Rendah, Sederhana atau Tinggi di atas.',
                  'No challenges for this level. Try switching to Low, Medium, or High above.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.inkColor),
            ),
          )
        else
          ...List.generate(tierChallenges.length, (idx) {
            final ch = tierChallenges[idx];
            final chImgBytes = (ch.photoUrl != null && ch.photoUrl!.isNotEmpty)
                ? _safeDecodeBase64(ch.photoUrl!)
                : null;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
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
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: theme.cardTint,
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            color: theme.primary,
                            fontWeight: FontWeight.w800,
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
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                                letterSpacing: 0.2,
                                color: theme.inkColor,
                              ),
                            ),
                            Text(
                              '${l10n.estimatedTime}: ${ch.estimatedMinutes} ${l10n.tr('minit', 'mins')}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.inkColor.withValues(alpha: 0.65),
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
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: theme.inkColor,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: () => _openCompleteAndFeedbackSheet(
                            ch, activePlan, theme),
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
                  Text(
                    ch.instruction,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      letterSpacing: 0.15,
                      color: theme.inkColor,
                    ),
                  ),
                  if (chImgBytes != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        chImgBytes,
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
                        backgroundColor: theme.cardTint.withValues(alpha: 0.8),
                        foregroundColor: theme.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () =>
                          _openCompleteAndFeedbackSheet(ch, activePlan, theme),
                      icon: const Icon(Icons.add_a_photo_rounded, size: 16),
                      label: Text(
                        ch.isCompleted
                            ? l10n.tr('Kemaskini Gambar & Feedback',
                                'Update Image & Feedback')
                            : l10n.tr('Habis Cabaran + Upload Gambar',
                                'Finish Challenge + Upload Photo'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 8),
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
            label: Text(
              l10n.tr('Tambah / Cuba Hobi Baharu', 'Add / Try New Hobby'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // TAB 2: PROGRESS / ANALYTIC DASHBOARD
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
        Text(
          l10n.tr('Kemajuan Saya', 'My Progress'),
          style: theme.headingStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: theme.inkColor,
          ),
        ),
        Text(
          l10n.tr('Papan Analitik perkembangan hobi anda ✨',
              'Your hobby growth Analytics Dashboard ✨'),
          style: TextStyle(
            fontSize: 13,
            color: theme.inkColor.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.cardTint.withValues(alpha: 0.75),
                theme.cardTint,
              ],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hobby Enjoyment Score',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: theme.inkColor,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    avgEnjoy,
                    style: theme.headingStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('Hebat! ⭐', 'Awesome! ⭐'),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: theme.inkColor,
                          ),
                        ),
                        Text(
                          l10n.tr(
                              '$doneCh daripada $totalCh cabaran telah diselesaikan',
                              '$doneCh of $totalCh challenges completed'),
                          style:
                              TextStyle(fontSize: 12.5, color: theme.inkColor),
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

        Row(
          children: [
            Expanded(
              child: _kpiCard(
                label: l10n.tr('Pelan Hobi', 'Hobby Plans'),
                value: '$totalPlans',
                icon: Icons.auto_awesome_rounded,
                theme: theme,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                label: l10n.tr('Cabaran Siap', 'Challenges Done'),
                value: '$doneCh / $totalCh',
                icon: Icons.flag_rounded,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Text(
          l10n.tr('Pencapaian Mengikut Tahap Kesukaran',
              'Progress by Difficulty Level'),
          style: theme.headingStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: theme.inkColor,
          ),
        ),
        const SizedBox(height: 10),
        if (byLevel.isEmpty)
          Text(l10n.noChallengeData, style: TextStyle(color: theme.inkColor))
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
                          fontWeight: FontWeight.w800,
                          color: theme.primary,
                        ),
                      ),
                      Text(
                        '$done / $total ${l10n.finished}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.inkColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: theme.cardTint.withValues(alpha: 0.5),
                      color: theme.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),

        Text(
          l10n.tr('Tema Hobi Paling Kerap Dicuba', 'Most Tried Hobby Themes'),
          style: theme.headingStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: theme.inkColor,
          ),
        ),
        const SizedBox(height: 10),
        if (topThemes.isEmpty)
          Text(l10n.noThemeData, style: TextStyle(color: theme.inkColor))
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
                      HobnexAgentService.localizeThemeName(
                          t['theme_name'] as String, widget.locale),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: theme.inkColor,
                      ),
                    ),
                  ),
                  Text(
                    '${t['cnt']} ${l10n.plans}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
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
            style: theme.headingStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: theme.primary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: theme.inkColor.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 3: PROFILE & SETTINGS
  // =========================================================================
  Widget _buildSettingsTab(HobnexThemeSpec theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        Text(
          l10n.settingsTitle,
          style: theme.headingStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: theme.inkColor,
          ),
        ),
        const SizedBox(height: 16),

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
                label: l10n.username,
                theme: theme,
              ),
              const SizedBox(height: 12),
              _softTextField(
                controller: _profileAgeCtrl,
                label: l10n.age,
                theme: theme,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          l10n.themeApp,
          style: theme.headingStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: theme.inkColor,
          ),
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
                        ? preset.cardTint.withValues(alpha: 0.85)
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
                          fontWeight: FontWeight.w800,
                          color: isSelected ? preset.primary : preset.inkColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preset.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: preset.inkColor.withValues(alpha: 0.72),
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

        Text(
          l10n.chooseLanguage,
          style: theme.headingStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: theme.inkColor,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.cardTint.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              _langPill(
                label: l10n.bahasaMalaysia,
                code: 'ms',
                theme: theme,
              ),
              _langPill(
                label: l10n.english,
                code: 'en',
                theme: theme,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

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
                SnackBar(
                  content: Text(l10n.saved),
                ),
              );
            },
            icon: const Icon(Icons.save_rounded),
            label: Text(
              l10n.saveChanges,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              backgroundColor: Colors.white.withValues(alpha: 0.92),
              side: const BorderSide(color: Colors.redAccent),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              await db.logout();
              widget.onLogout();
            },
            icon: const Icon(Icons.logout_rounded),
            label: Text(
              l10n.logout,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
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
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active
                  ? theme.primary
                  : theme.inkColor.withValues(alpha: 0.72),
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
      style: TextStyle(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: theme.inkColor,
      ),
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