import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/hobnex_models.dart';

class HobnexDatabase {
  static final HobnexDatabase instance = HobnexDatabase._init();
  static Database? _database;

  HobnexDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('hobnex_teen_v3.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        age INTEGER NOT NULL DEFAULT 16,
        theme_key TEXT NOT NULL DEFAULT 'natural_sage',
        default_budget REAL NOT NULL DEFAULT 15.0,
        default_minutes INTEGER NOT NULL DEFAULT 30,
        is_logged_in INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE trial_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        theme_name TEXT NOT NULL,
        hobby_title TEXT NOT NULL,
        description TEXT NOT NULL,
        materials_text TEXT NOT NULL,
        difficulty_label TEXT NOT NULL,
        estimated_minutes INTEGER NOT NULL,
        budget_used REAL NOT NULL,
        available_resources TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE mini_challenges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL,
        difficulty_level TEXT NOT NULL,
        title TEXT NOT NULL,
        instruction TEXT NOT NULL,
        estimated_minutes INTEGER NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        photo_path TEXT,
        enjoyment_rating INTEGER,
        feedback_mood TEXT,
        feedback_note TEXT,
        next_suggestion TEXT,
        FOREIGN KEY (plan_id) REFERENCES trial_plans(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE feed_posts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        user_name TEXT NOT NULL,
        hobby_title TEXT NOT NULL,
        challenge_title TEXT NOT NULL,
        difficulty_level TEXT NOT NULL,
        photo_path TEXT NOT NULL,
        enjoyment_rating INTEGER NOT NULL,
        feedback_mood TEXT NOT NULL,
        feedback_note TEXT NOT NULL,
        next_suggestion TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
  }

  // --- AUTH: CIPTA AKAUN, LOG IN, LOG OUT ---
  Future<AppUser?> registerUser({
    required String name,
    required String email,
    required String password,
    required int age,
    required String themeKey,
  }) async {
    final db = await database;
    await db.update('users', {'is_logged_in': 0});
    final id = await db.insert('users', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'age': age,
      'theme_key': themeKey,
      'default_budget': 15.0,
      'default_minutes': 30,
      'is_logged_in': 1,
    });
    return getUserById(id);
  }

  Future<AppUser?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email.trim().toLowerCase(), password],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final userId = rows.first['id'] as int;
    await db.update('users', {'is_logged_in': 0});
    await db.update(
      'users',
      {'is_logged_in': 1},
      where: 'id = ?',
      whereArgs: [userId],
    );
    return getUserById(userId);
  }

  Future<void> logoutAll() async {
    final db = await database;
    await db.update('users', {'is_logged_in': 0});
  }

  Future<AppUser?> getLoggedInUser() async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'is_logged_in = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> getUserById(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  // --- SETTINGS: UBAH PROFIL & TEMA ---
  Future<void> updateProfileAndTheme({
    required int userId,
    required String name,
    required int age,
    required String themeKey,
    required double defaultBudget,
    required int defaultMinutes,
  }) async {
    final db = await database;
    await db.update(
      'users',
      {
        'name': name.trim(),
        'age': age,
        'theme_key': themeKey,
        'default_budget': defaultBudget,
        'default_minutes': defaultMinutes,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // --- PELAN HOBI & 3 MINI CHALLENGES ---
  Future<int> saveGeneratedPlanWithChallenges({
    required int userId,
    required GeneratedHobbyResult generated,
    required double budgetUsed,
    required String availableResources,
    required List<Map<String, dynamic>> challenges,
  }) async {
    final db = await database;
    final planId = await db.insert('trial_plans', {
      'user_id': userId,
      'theme_name': generated.themeName,
      'hobby_title': generated.hobbyTitle,
      'description': generated.description,
      'materials_text': generated.requiredMaterials.join(', '),
      'difficulty_label': generated.difficultyLevel,
      'estimated_minutes': generated.estimatedMinutes,
      'budget_used': budgetUsed,
      'available_resources': availableResources,
      'status': 'active',
      'created_at': DateTime.now().toIso8601String(),
    });

    for (final ch in challenges) {
      await db.insert('mini_challenges', {
        'plan_id': planId,
        'difficulty_level': ch['difficulty_level'],
        'title': ch['title'],
        'instruction': ch['instruction'],
        'estimated_minutes': ch['estimated_minutes'],
        'is_completed': 0,
      });
    }
    return planId;
  }

  Future<List<TrialPlanModel>> getUserPlans(int userId) async {
    final db = await database;
    final rows = await db.query(
      'trial_plans',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
    return rows.map(TrialPlanModel.fromMap).toList();
  }

  Future<List<MiniChallengeModel>> getChallengesForPlan(int planId) async {
    final db = await database;
    final rows = await db.query(
      'mini_challenges',
      where: 'plan_id = ?',
      whereArgs: [planId],
      orderBy: 'id ASC',
    );
    return rows.map(MiniChallengeModel.fromMap).toList();
  }

  // --- SELESAI CABARAN + UPLOAD GAMBAR + FEEDBACK + SIMPAN KE FEED ---
  Future<void> completeChallengeAndPublishFeed({
    required int challengeId,
    required int userId,
    required String userName,
    required String hobbyTitle,
    required String challengeTitle,
    required String difficultyLevel,
    required String photoPath,
    required int enjoymentRating,
    required String feedbackMood,
    required String feedbackNote,
    required String nextSuggestion,
  }) async {
    final db = await database;
    await db.update(
      'mini_challenges',
      {
        'is_completed': 1,
        'photo_path': photoPath,
        'enjoyment_rating': enjoymentRating,
        'feedback_mood': feedbackMood,
        'feedback_note': feedbackNote,
        'next_suggestion': nextSuggestion,
      },
      where: 'id = ?',
      whereArgs: [challengeId],
    );

    if (photoPath.isNotEmpty) {
      await db.insert('feed_posts', {
        'user_id': userId,
        'user_name': userName,
        'hobby_title': hobbyTitle,
        'challenge_title': challengeTitle,
        'difficulty_level': difficultyLevel,
        'photo_path': photoPath,
        'enjoyment_rating': enjoymentRating,
        'feedback_mood': feedbackMood,
        'feedback_note': feedbackNote,
        'next_suggestion': nextSuggestion,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<List<FeedPostModel>> getAllFeedPosts() async {
    final db = await database;
    final rows = await db.query('feed_posts', orderBy: 'id DESC');
    return rows.map(FeedPostModel.fromMap).toList();
  }

  // --- ANALYTICAL DASHBOARD ---
  Future<Map<String, dynamic>> getUserAnalytics(int userId) async {
    final db = await database;

    final plansCountRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM trial_plans WHERE user_id = ?',
      [userId],
    );
    final totalChRes = await db.rawQuery('''
      SELECT COUNT(*) AS cnt FROM mini_challenges mc
      JOIN trial_plans tp ON mc.plan_id = tp.id
      WHERE tp.user_id = ?
    ''', [userId]);
    final doneChRes = await db.rawQuery('''
      SELECT COUNT(*) AS cnt FROM mini_challenges mc
      JOIN trial_plans tp ON mc.plan_id = tp.id
      WHERE tp.user_id = ? AND mc.is_completed = 1
    ''', [userId]);
    final avgScoreRes = await db.rawQuery('''
      SELECT AVG(mc.enjoyment_rating) AS avg_score FROM mini_challenges mc
      JOIN trial_plans tp ON mc.plan_id = tp.id
      WHERE tp.user_id = ? AND mc.enjoyment_rating IS NOT NULL
    ''', [userId]);
    final levelBreakdown = await db.rawQuery('''
      SELECT mc.difficulty_level,
             COUNT(*) AS total,
             SUM(CASE WHEN mc.is_completed = 1 THEN 1 ELSE 0 END) AS done
      FROM mini_challenges mc
      JOIN trial_plans tp ON mc.plan_id = tp.id
      WHERE tp.user_id = ?
      GROUP BY mc.difficulty_level
    ''', [userId]);
    final topThemes = await db.rawQuery('''
      SELECT theme_name, COUNT(*) AS cnt
      FROM trial_plans
      WHERE user_id = ?
      GROUP BY theme_name
      ORDER BY cnt DESC
    ''', [userId]);

    return {
      'total_plans': Sqflite.firstIntValue(plansCountRes) ?? 0,
      'total_challenges': Sqflite.firstIntValue(totalChRes) ?? 0,
      'done_challenges': Sqflite.firstIntValue(doneChRes) ?? 0,
      'avg_enjoyment': avgScoreRes.isNotEmpty
          ? ((avgScoreRes.first['avg_score'] as num?)?.toDouble() ?? 0.0)
          : 0.0,
      'by_level': levelBreakdown,
      'top_themes': topThemes,
    };
  }
}
