/// How much AI the user has left today (`GET /api/v1/ai/usage`).
class AiUsage {
  const AiUsage({
    required this.available,
    required this.usedToday,
    required this.dailyLimit,
    required this.remainingToday,
  });

  /// Whether the server has an AI provider configured at all.
  final bool available;
  final int usedToday;
  final int dailyLimit;
  final int remainingToday;

  factory AiUsage.fromJson(Map<String, dynamic> json) => AiUsage(
    available: (json['available'] as bool?) ?? false,
    usedToday: (json['usedToday'] as num?)?.toInt() ?? 0,
    dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 0,
    remainingToday: (json['remainingToday'] as num?)?.toInt() ?? 0,
  );
}
