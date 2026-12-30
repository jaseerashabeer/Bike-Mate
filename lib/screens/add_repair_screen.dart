import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AddRepairScreen extends StatefulWidget {
  final int vehicleId;
  // Passing the name/number string to show in the read-only top field
  final String vehicleDisplayName; 

  const AddRepairScreen({
    Key? key,
    required this.vehicleId,
    required this.vehicleDisplayName,
  }) : super(key: key);

  @override
  State<AddRepairScreen> createState() => _AddRepairScreenState();
}

class _AddRepairScreenState extends State<AddRepairScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Text Controllers
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _expenseForController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController(text: "0.00");

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Initialize date field with today's date format matching the UI (DD-MM-YYYY)
    _dateController.text = DateFormat('dd-MM-yyyy').format(_selectedDate);
  }

  @override
  void dispose() {
    _dateController.dispose();
    _expenseForController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  // Date picker selection function
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  void _saveRepairToDatabase() async {
    if (_formKey.currentState!.validate()) {
      
      // 📝 DATABASE MAPPING:
      // Map these variables to your database insert query:
      int vId = widget.vehicleId;
      String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate); // Standard SQL format
      String expenseCategory = _expenseForController.text.trim();
      String description = _descriptionController.text.trim();
      double costAmount = double.parse(_amountController.text.trim());

      // Example DB Call (uncomment and link your db helper helper here):
      // await MyDatabaseHelper.insertRepair(
      //   vehicleId: vId,
      //   date: formattedDate,
      //   expenseFor: expenseCategory,
      //   repairDescription: description,
      //   cost: costAmount,
      // );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Repair record successfully saved!')),
      );

      Navigator.pop(context, true);
    }
  }

  // Helper widget to keep field design matching your screenshot
  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0, left: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.indigo, // Matching the dark purple/indigo label color
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({String? hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Light lavender background color matching your screenshot UI container
    return Scaffold(
      backgroundColor: const Color(0xffdfc5f3), 
      appBar: AppBar(
        title: const Text('Add Repair Entry'),
        backgroundColor: const Color(0xff4a148c), // Deep purple app bar
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Vehicle (Read-Only)
              _buildFieldLabel("Vehicle"),
              TextFormField(
                initialValue: widget.vehicleDisplayName,
                readOnly: true,
                decoration: _buildInputDecoration(),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),

              // 2. Date Picker
              _buildFieldLabel("Date"),
              TextFormField(
                controller: _dateController,
                readOnly: true,
                onTap: () => _selectDate(context),
                decoration: _buildInputDecoration(
                  suffixIcon: const Icon(Icons.calendar_month_outlined, color: Colors.black54),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Expenses For
              _buildFieldLabel("Expenses For"),
              TextFormField(
                controller: _expenseForController,
                decoration: _buildInputDecoration(hintText: "e.g. Vehicle Buy Cost"),
                validator: (val) => val!.trim().isEmpty ? "Field cannot be empty" : null,
              ),
              const SizedBox(height: 16),

              // 4. Repair Description
              _buildFieldLabel("Repair description"),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: _buildInputDecoration(hintText: "Describe the repair work..."),
                validator: (val) => val!.trim().isEmpty ? "Please fill in details" : null,
              ),
              const SizedBox(height: 16),

              // 5. Expenses (Rs)
              _buildFieldLabel("Expenses (Rs)"),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _buildInputDecoration(),
                validator: (val) {
                  if (val == null || double.tryParse(val) == null) {
                    return "Enter a numeric values";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // 6. Save Button
              ElevatedButton(
                onPressed: _saveRepairToDatabase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff4a148c), // Deep Purple
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Repair',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}