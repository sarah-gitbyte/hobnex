import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../models/hobnex_models.dart';

class HobnexFirebaseService {
  static final HobnexFirebaseService instance = HobnexFirebaseService._init();
  HobnexFirebaseService._init();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- AUTH ---
  Future<AppUser?> registerUser({
    required String name,
    required String email,
    required String password,
    required int age,
    required String themeKey,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final uid = cred.user!.uid;

    final userData = {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'age': age,
      'theme_key': themeKey,
      'default_budget': 15.0,
      'default_minutes': 30,
      'created_at': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('users').doc(uid).set(userData);
    return AppUser.fromMap(userData, uid);
  }

  Future<AppUser?> loginUser({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    return getUserProfile(cred.user!.uid);
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.data()!, uid);
  }

  // --- SETTINGS ---
  Future<void> updateProfileAndTheme({
    required String uid,
    required String name,
    required int age,
    required String themeKey,
    required double defaultBudget,
    required int defaultMinutes,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'name': name.trim(),
      'age': age,
      'theme_key': themeKey,
      'default_budget': defaultBudget,
      'default_minutes': defaultMinutes,
    });
  }

  // --- MEMORI SEJARAH UNTUK AGENTIC AI ---
  Future<List<String>> getUserFeedbackHistory(String uid) async {
    final snap = await _firestore
        .collection('mini_challenges')
        .where('user_id', isEqualTo: uid)
        .where('is_completed', isEqualTo: true)
        .limit(10)
        .get();

    return snap.docs.map((d) {
      final data = d.data();
      return '${data['title']} (Rating: ${data['enjoyment_rating']}/5, Mood: ${data['feedback_mood']})';
    }).toList();
  }

  // --- PELAN & CABARAN ---
  Future<String> saveGeneratedPlanWithChallenges({
    required String uid,
    required GeneratedHobbyResult generated,
    required double budgetUsed,
    required String availableResources,
    required List<Map<String, dynamic>> challenges,
  }) async {
    final planRef = await _firestore.collection('trial_plans').add({
      'user_id': uid,
      'theme_name': generated.themeName,
      'hobby_title': generated.hobbyTitle,
      'description': generated.description,
      'materials_text': generated.requiredMaterials.join(', '),
      'difficulty_label': generated.difficultyLevel,
      'estimated_minutes': generated.estimatedMinutes,
      'budget_used': budgetUsed,
      'available_resources': availableResources,
      'created_at': FieldValue.serverTimestamp(),
    });

    for (final ch in challenges) {
      await _firestore.collection('mini_challenges').add({
        'plan_id': planRef.id,
        'user_id': uid,
        'difficulty_level':
            (ch['difficulty_level']?.toString() ?? 'low').toLowerCase(),
        'title': ch['title'] ?? '',
        'instruction': ch['instruction'] ?? '',
        'estimated_minutes': ch['estimated_minutes'] ?? 15,
        'is_completed': false,
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    return planRef.id;
  }

  Future<List<TrialPlanModel>> getUserPlans(String uid) async {
    final snap = await _firestore
        .collection('trial_plans')
        .where('user_id', isEqualTo: uid)
        .get();

    final list = snap.docs
        .map((d) => TrialPlanModel.fromMap(d.data(), d.id))
        .toList();
    return list.reversed.toList();
  }

  Future<List<MiniChallengeModel>> getChallengesForPlan(String planId) async {
    final snap = await _firestore
        .collection('mini_challenges')
        .where('plan_id', isEqualTo: planId)
        .get();

    return snap.docs
        .map((d) => MiniChallengeModel.fromMap(d.data(), d.id))
        .toList()
      ..sort((a, b) {
        final aLevel = a.difficultyLevel.toLowerCase();
        final bLevel = b.difficultyLevel.toLowerCase();
        if (aLevel == bLevel) return 0;
        if (aLevel == 'low') return -1;
        if (bLevel == 'low') return 1;
        if (aLevel == 'mid') return -1;
        return 1;
      });
  }

  // --- SIMPAN GAMBAR BASE64 KE FIRESTORE (SERASI WEB & ANDROID) ---
  Future<void> completeChallengeAndPublishFeed({
    required String challengeId,
    required String uid,
    required String userName,
    required String hobbyTitle,
    required String challengeTitle,
    required String difficultyLevel,
    XFile? photoFile,
    required int enjoymentRating,
    required String feedbackMood,
    required String feedbackNote,
    required String nextSuggestion,
  }) async {
    String base64Image = '';

    if (photoFile != null) {
      final bytes = await photoFile.readAsBytes();
      base64Image = base64Encode(bytes);
    }

    await _firestore.collection('mini_challenges').doc(challengeId).set({
      'user_id': uid,
      'title': challengeTitle,
      'difficulty_level': difficultyLevel,
      'is_completed': true,
      if (base64Image.isNotEmpty) 'photo_url': base64Image,
      'enjoyment_rating': enjoymentRating,
      'feedback_mood': feedbackMood,
      'feedback_note': feedbackNote,
      'next_suggestion': nextSuggestion,
    }, SetOptions(merge: true));

    if (base64Image.isNotEmpty) {
      await _firestore.collection('feed_posts').add({
        'user_id': uid,
        'user_name': userName,
        'hobby_title': hobbyTitle,
        'challenge_title': challengeTitle,
        'difficulty_level': difficultyLevel,
        'photo_url': base64Image,
        'enjoyment_rating': enjoymentRating,
        'feedback_mood': feedbackMood,
        'feedback_note': feedbackNote,
        'next_suggestion': nextSuggestion,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<List<FeedPostModel>> getAllFeedPosts() async {
    final snap = await _firestore.collection('feed_posts').get();

    final docsWithTime = snap.docs.map((d) {
      final raw = Map<String, dynamic>.from(d.data());
      final ts = raw['created_at'];
      DateTime sortTime = DateTime.fromMillisecondsSinceEpoch(0);
      if (ts is Timestamp) {
        sortTime = ts.toDate();
        raw['created_at'] = sortTime.toIso8601String();
      } else if (ts is String) {
        sortTime = DateTime.tryParse(ts) ?? sortTime;
      } else {
        sortTime = DateTime.now();
        raw['created_at'] = sortTime.toIso8601String();
      }
      return {'model': FeedPostModel.fromMap(raw, d.id), 'time': sortTime};
    }).toList();

    docsWithTime.sort(
      (a, b) => (b['time'] as DateTime).compareTo(a['time'] as DateTime),
    );

    return docsWithTime.map((e) => e['model'] as FeedPostModel).toList();
  }

  // --- ANALYTICAL DASHBOARD ---
  Future<Map<String, dynamic>> getUserAnalytics(String uid) async {
    final plansSnap = await _firestore
        .collection('trial_plans')
        .where('user_id', isEqualTo: uid)
        .get();

    final chSnap = await _firestore
        .collection('mini_challenges')
        .where('user_id', isEqualTo: uid)
        .get();

    int totalPlans = plansSnap.docs.length;
    int totalChallenges = chSnap.docs.length;
    int doneChallenges = 0;
    double ratingSum = 0;
    int ratingCount = 0;

    final Map<String, Map<String, int>> levelStats = {
      'low': {'total': 0, 'done': 0},
      'mid': {'total': 0, 'done': 0},
      'high': {'total': 0, 'done': 0},
    };

    for (final doc in chSnap.docs) {
      final data = doc.data();
      final lvl = (data['difficulty_level'] as String? ?? 'low').toLowerCase();
      final isDone = data['is_completed'] as bool? ?? false;
      final rating = data['enjoyment_rating'] as int?;

      levelStats.putIfAbsent(lvl, () => {'total': 0, 'done': 0});
      levelStats[lvl]!['total'] = (levelStats[lvl]!['total'] ?? 0) + 1;

      if (isDone) {
        doneChallenges++;
        levelStats[lvl]!['done'] = (levelStats[lvl]!['done'] ?? 0) + 1;
      }
      if (rating != null) {
        ratingSum += rating;
        ratingCount++;
      }
    }

    final Map<String, int> themeCounts = {};
    for (final doc in plansSnap.docs) {
      final tName = doc.data()['theme_name'] as String? ?? 'Lain-lain';
      themeCounts[tName] = (themeCounts[tName] ?? 0) + 1;
    }

    final byLevel = levelStats.entries
        .where((e) => (e.value['total'] ?? 0) > 0)
        .map((e) => {
              'difficulty_level': e.key,
              'total': e.value['total'] ?? 0,
              'done': e.value['done'] ?? 0,
            })
        .toList();

    final topThemes = themeCounts.entries
        .map((e) => {'theme_name': e.key, 'cnt': e.value})
        .toList()
      ..sort((a, b) => (b['cnt'] as int).compareTo(a['cnt'] as int));

    return {
      'total_plans': totalPlans,
      'total_challenges': totalChallenges,
      'done_challenges': doneChallenges,
      'avg_enjoyment': ratingCount == 0 ? 0.0 : ratingSum / ratingCount,
      'by_level': byLevel,
      'top_themes': topThemes,
    };
  }
}