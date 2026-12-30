import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/expense.dart';

class ExpenseCard extends StatelessWidget {
  final Expense expense;

  const ExpenseCard({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);
    final isSalary = expense.isSalary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7E2F2)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isSalary ? const Color(0xFFE3ECFF) : const Color(0xFFFCEEE0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isSalary ? Icons.badge_outlined : Icons.receipt_long_outlined,
              color: isSalary ? const Color(0xFF3D66E0) : const Color(0xFFC77A1F),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.expenseName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  "${expense.expenseNo} · ${expense.createdAt}",
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            "₹${expense.amount.toStringAsFixed(2)}",
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: brand),
          ),
        ],
      ),
    );
  }
}
