class TransactionModel {
  final String id;
  final String userId;
  final double amount;
  final String category;
  final String merchant;
  final String? note;
  final DateTime date;
  final String logMethod; // 'voice', 'receipt', 'manual', 'import'
  final String? receiptUrl;
  final DateTime createdAt;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.merchant,
    this.note,
    required this.date,
    required this.logMethod,
    this.receiptUrl,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      merchant: json['merchant'] as String? ?? '',
      note: json['note'] as String?,
      date: DateTime.parse(json['date'] as String),
      logMethod: json['log_method'] as String? ?? 'manual',
      receiptUrl: json['receipt_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'amount': amount,
    'category': category,
    'merchant': merchant,
    'note': note,
    'date': date.toIso8601String().split('T')[0],
    'log_method': logMethod,
    'receipt_url': receiptUrl,
    'created_at': createdAt.toIso8601String(),
  };

  TransactionModel copyWith({
    String? id,
    String? userId,
    double? amount,
    String? category,
    String? merchant,
    String? note,
    DateTime? date,
    String? logMethod,
    String? receiptUrl,
    DateTime? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      date: date ?? this.date,
      logMethod: logMethod ?? this.logMethod,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

const List<String> kCategories = [
  'Food',
  'Transport',
  'Shopping',
  'Entertainment',
  'Health',
  'Utilities',
  'Other',
];
