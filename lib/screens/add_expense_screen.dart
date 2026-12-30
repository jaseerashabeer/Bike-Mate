import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../constants.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();

  final _expenseNameController = TextEditingController();
  final _expenseAmountController = TextEditingController();

  final _staffNoController = TextEditingController();
  final _salaryAmountController = TextEditingController();
  final _shiftNoController = TextEditingController();

  bool _isSalary = false;
  bool _saving = false;

  @override
  void dispose() {
    _expenseNameController.dispose();
    _expenseAmountController.dispose();
    _staffNoController.dispose();
    _salaryAmountController.dispose();
    _shiftNoController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final result = _isSalary
        ? await ApiClient.addSalary(
            staffNo: _staffNoController.text.trim(),
            salaryAmount: double.tryParse(_salaryAmountController.text.trim()) ?? 0,
            shiftNo: _shiftNoController.text.trim().isEmpty
                ? "-"
                : _shiftNoController.text.trim(),
          )
        : await ApiClient.addExpense(
            expenseName: _expenseNameController.text.trim(),
            expenseAmount: double.tryParse(_expenseAmountController.text.trim()) ?? 0,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (result["success"] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isSalary ? "Salary recorded" : "Expense added")),
      );
      Navigator.pop(context, true); // signal expenses screen to refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result["message"]?.toString() ?? "Failed to save"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F2FB),
      appBar: AppBar(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text("Add Expense", style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _sectionCard(
              title: "Type",
              child: _buildKindToggle(brand),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: _isSalary ? "Salary Details" : "Expense Details",
              child: _isSalary ? _buildSalaryFields() : _buildExpenseFields(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brand,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isSalary ? "Save Salary" : "Save Expense",
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E2F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: Color(0xFF1F1233),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildKindToggle(Color brand) {
    return Row(
      children: [
        Expanded(
          child: ChoiceChip(
            label: const Text("Expense"),
            selected: !_isSalary,
            onSelected: (_) => setState(() => _isSalary = false),
            selectedColor: brand,
            labelStyle: TextStyle(
              color: !_isSalary ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
            ),
            backgroundColor: const Color(0xFFF6F2FB),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ChoiceChip(
            label: const Text("Salary"),
            selected: _isSalary,
            onSelected: (_) => setState(() => _isSalary = true),
            selectedColor: brand,
            labelStyle: TextStyle(
              color: _isSalary ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
            ),
            backgroundColor: const Color(0xFFF6F2FB),
          ),
        ),
      ],
    );
  }

  Widget _buildExpenseFields() {
    return Column(
      children: [
        _textField(
          controller: _expenseNameController,
          label: "Expense Name",
          hint: "e.g. Office Rent",
          required: true,
        ),
        const SizedBox(height: 12),
        _textField(
          controller: _expenseAmountController,
          label: "Amount",
          hint: "0.00",
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    );
  }

  Widget _buildSalaryFields() {
    return Column(
      children: [
        _textField(
          controller: _staffNoController,
          label: "Staff (ID or Code)",
          hint: "e.g. TLR-0001",
          required: true,
        ),
        const SizedBox(height: 12),
        _textField(
          controller: _salaryAmountController,
          label: "Salary Amount",
          hint: "0.00",
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 12),
        _textField(
          controller: _shiftNoController,
          label: "Shift No",
          hint: "optional",
        ),
      ],
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: required ? "$label *" : label,
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF6F2FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
      validator: required
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return "$label is required";
              }
              return null;
            }
          : null,
    );
  }
}
