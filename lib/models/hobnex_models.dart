class AppUser {
  final int id;
  final String name;
  final String email;
  final String password;
  final int age;
  final String themeKey;
  final double defaultBudget;
  final int defaultMinutes;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.age,
    required this.themeKey,
    required this.defaultBudget,
    required this.defaultMinutes,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as int,
      name: map['name'] as String,
      email: map['email'] as String,
      password: map['password'] as String,
      age: map['age'] as int? ?? 16,
      themeKey: map['theme_key'] as String? ?? 'natural_sage',
      defaultBudget: (map['default_budget'] as num?)?.toDouble() ?? 15.0,
      defaultMinutes: map['default_minutes'] as int? ?? 30,
    );
  }
}

class GeneratedHobbyResult {
  final String themeName;
  final String hobbyTitle;
  final String description;
  final List<String> requiredMaterials;
  final String difficultyLevel;
  final int estimatedMinutes;
  final double estimatedCost;
  final String nextHobbySuggestion;

  GeneratedHobbyResult({
    required this.themeName,
    required this.hobbyTitle,
    required this.description,
    required this.requiredMaterials,
    required this.difficultyLevel,
    required this.estimatedMinutes,
    required this.estimatedCost,
    required this.nextHobbySuggestion,
  });
}

class TrialPlanModel {
  final int id;
  final int userId;
  final String themeName;
  final String hobbyTitle;
  final String description;
  final String materialsText;
  final String difficultyLabel;
  final int estimatedMinutes;
  final double budgetUsed;
  final String availableResources;
  final String status;
  final String createdAt;

  TrialPlanModel({
    required this.id,
    required this.userId,
    required this.themeName,
    required this.hobbyTitle,
    required this.description,
    required this.materialsText,
    required this.difficultyLabel,
    required this.estimatedMinutes,
    required this.budgetUsed,
    required this.availableResources,
    required this.status,
    required this.createdAt,
  });

  factory TrialPlanModel.fromMap(Map<String, dynamic> map) {
    return TrialPlanModel(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      themeName: map['theme_name'] as String,
      hobbyTitle: map['hobby_title'] as String,
      description: map['description'] as String,
      materialsText: map['materials_text'] as String,
      difficultyLabel: map['difficulty_label'] as String,
      estimatedMinutes: map['estimated_minutes'] as int? ?? 20,
      budgetUsed: (map['budget_used'] as num?)?.toDouble() ?? 0.0,
      availableResources: map['available_resources'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] as String? ?? '',
    );
  }
}

class MiniChallengeModel {
  final int id;
  final int planId;
  final String difficultyLevel; // low, mid, high
  final String title;
  final String instruction;
  final int estimatedMinutes;
  final bool isCompleted;
  final String? photoPath;
  final int? enjoymentRating;
  final String? feedbackMood;
  final String? feedbackNote;
  final String? nextSuggestion;

  MiniChallengeModel({
    required this.id,
    required this.planId,
    required this.difficultyLevel,
    required this.title,
    required this.instruction,
    required this.estimatedMinutes,
    required this.isCompleted,
    this.photoPath,
    this.enjoymentRating,
    this.feedbackMood,
    this.feedbackNote,
    this.nextSuggestion,
  });

  factory MiniChallengeModel.fromMap(Map<String, dynamic> map) {
    return MiniChallengeModel(
      id: map['id'] as int,
      planId: map['plan_id'] as int,
      difficultyLevel: map['difficulty_level'] as String? ?? 'low',
      title: map['title'] as String,
      instruction: map['instruction'] as String,
      estimatedMinutes: map['estimated_minutes'] as int? ?? 15,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      photoPath: map['photo_path'] as String?,
      enjoymentRating: map['enjoyment_rating'] as int?,
      feedbackMood: map['feedback_mood'] as String?,
      feedbackNote: map['feedback_note'] as String?,
      nextSuggestion: map['next_suggestion'] as String?,
    );
  }
}

class FeedPostModel {
  final int id;
  final int userId;
  final String userName;
  final String hobbyTitle;
  final String challengeTitle;
  final String difficultyLevel;
  final String photoPath;
  final int enjoymentRating;
  final String feedbackMood;
  final String feedbackNote;
  final String nextSuggestion;
  final String createdAt;

  FeedPostModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.hobbyTitle,
    required this.challengeTitle,
    required this.difficultyLevel,
    required this.photoPath,
    required this.enjoymentRating,
    required this.feedbackMood,
    required this.feedbackNote,
    required this.nextSuggestion,
    required this.createdAt,
  });

  factory FeedPostModel.fromMap(Map<String, dynamic> map) {
    return FeedPostModel(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      userName: map['user_name'] as String? ?? 'Pengguna',
      hobbyTitle: map['hobby_title'] as String? ?? 'Hobi',
      challengeTitle: map['challenge_title'] as String? ?? 'Cabaran Mini',
      difficultyLevel: map['difficulty_level'] as String? ?? 'low',
      photoPath: map['photo_path'] as String? ?? '',
      enjoymentRating: map['enjoyment_rating'] as int? ?? 4,
      feedbackMood: map['feedback_mood'] as String? ?? 'Seronok',
      feedbackNote: map['feedback_note'] as String? ?? '',
      nextSuggestion: map['next_suggestion'] as String? ?? '',
      createdAt: map['created_at'] as String? ?? '',
    );
  }
}
