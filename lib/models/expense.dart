class Expense {
  final int id;
  final String expenseNo;
  final String expenseName;
  final double amount;
  final String createdAt;
  final bool isSalary;
  final String? staffNo;
  final String? shiftNo;
  final double? salaryAmount;

  Expense({
    required this.id,
    required this.expenseNo,
    required this.expenseName,
    required this.amount,
    required this.createdAt,
    required this.isSalary,
    this.staffNo,
    this.shiftNo,
    this.salaryAmount,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    double? toDoubleOrNull(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    int toInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? 0;
    }

    return Expense(
      id: toInt(json['id']),
      expenseNo: (json['expense_no'] ?? '-').toString(),
      expenseName: (json['expense_name'] ?? '-').toString(),
      amount: toDouble(json['amount']),
      createdAt: (json['created_at'] ?? '').toString(),
      isSalary: json['is_salary'] == true,
      staffNo: json['staff_no']?.toString(),
      shiftNo: json['shift_no']?.toString(),
      salaryAmount: toDoubleOrNull(json['salary_amount']),
    );
  }
}
