/// Where a fixed monthly bill belongs.
enum ExpenseCategory {
  home('Casa'),
  vehicle('Veículo');

  const ExpenseCategory(this.label);
  final String label;
}

/// A fixed monthly bill or debt (rent, energy, car installment, loan...).
class FixedExpense {
  const FixedExpense({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDay,
    required this.category,
  });

  factory FixedExpense.fromJson(Map<String, dynamic> json) => FixedExpense(
    id: json['id'].toString(),
    name: json['name'] as String,
    amount: (json['amount'] as num).toDouble(),
    dueDay: (json['dueDay'] as num).toInt(),
    category: ExpenseCategory.values.byName(json['category'] as String),
  );

  /// Empty for an expense not saved yet.
  final String id;
  final String name;

  /// Monthly amount (R$).
  final double amount;

  /// Day of the month the bill is due (1-31).
  final int dueDay;
  final ExpenseCategory category;

  bool get isNew => id.isEmpty;

  Map<String, dynamic> toJson() => {
    'name': name,
    'amount': amount,
    'dueDay': dueDay,
    'category': category.name,
  };

  FixedExpense copyWith({
    String? id,
    String? name,
    double? amount,
    int? dueDay,
    ExpenseCategory? category,
  }) => FixedExpense(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    dueDay: dueDay ?? this.dueDay,
    category: category ?? this.category,
  );

  /// Monthly totals per category.
  static double totalOf(List<FixedExpense> list, ExpenseCategory category) =>
      list
          .where((e) => e.category == category)
          .fold(0.0, (sum, e) => sum + e.amount);
}
