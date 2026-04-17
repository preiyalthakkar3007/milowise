class BudgetModel {
  final String id;
  final String userId;
  final String category;
  final double monthlyLimit;

  const BudgetModel({
    required this.id,
    required this.userId,
    required this.category,
    required this.monthlyLimit,
  });

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      category: json['category'] as String,
      monthlyLimit: (json['monthly_limit'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'category': category,
    'monthly_limit': monthlyLimit,
  };
}
