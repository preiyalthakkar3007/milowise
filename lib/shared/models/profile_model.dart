class ProfileModel {
  final String id;
  final String? name;
  final int skinId;
  final int xp;
  final int level;
  final int streak;
  final DateTime? lastLogDate;
  final double? monthlyBudget;
  final String? leagueName;
  final bool leagueOptIn;
  final DateTime createdAt;

  const ProfileModel({
    required this.id,
    this.name,
    this.skinId = 0,
    this.xp = 0,
    this.level = 1,
    this.streak = 0,
    this.lastLogDate,
    this.monthlyBudget,
    this.leagueName,
    this.leagueOptIn = false,
    required this.createdAt,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      name: json['name'] as String?,
      skinId: json['skin_id'] as int? ?? 0,
      xp: json['xp'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      streak: json['streak'] as int? ?? 0,
      lastLogDate: json['last_log_date'] != null
          ? DateTime.parse(json['last_log_date'] as String)
          : null,
      monthlyBudget: (json['monthly_budget'] as num?)?.toDouble(),
      leagueName: json['league_name'] as String?,
      leagueOptIn: json['league_opt_in'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'skin_id': skinId,
    'xp': xp,
    'level': level,
    'streak': streak,
    'last_log_date': lastLogDate?.toIso8601String().split('T')[0],
    'monthly_budget': monthlyBudget,
    'created_at': createdAt.toIso8601String(),
  };

  ProfileModel copyWith({
    String? id,
    String? name,
    int? skinId,
    int? xp,
    int? level,
    int? streak,
    DateTime? lastLogDate,
    double? monthlyBudget,
    String? leagueName,
    bool? leagueOptIn,
    DateTime? createdAt,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      skinId: skinId ?? this.skinId,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      lastLogDate: lastLogDate ?? this.lastLogDate,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      leagueName: leagueName ?? this.leagueName,
      leagueOptIn: leagueOptIn ?? this.leagueOptIn,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// The stored streak only resets the next time you log, so after a missed
  /// day it would still show the old number. This is the streak as of today.
  int get activeStreak {
    final last = lastLogDate;
    if (last == null) return 0;
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final lastDay = DateTime.utc(last.year, last.month, last.day);
    return today.difference(lastDay).inDays <= 1 ? streak : 0;
  }

  int get xpForNextLevel => (level * 500);
  int get xpInCurrentLevel => xp - ((level - 1) * 500);
  double get xpProgress => xpInCurrentLevel / 500.0;
}
