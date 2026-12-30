import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_client.dart';
import '../constants.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _modelYearController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _ownersController = TextEditingController();
  final _registrationNoController = TextEditingController();
  final _rcNumberController = TextEditingController();
  final _kmsDrivenController = TextEditingController();
  final _insuranceStartDateController = TextEditingController();
  final _insuranceEndDateController = TextEditingController();
  final _rcBookStartDateController = TextEditingController();
  final _rcBookEndDateController = TextEditingController();
  final _purchaseDateController = TextEditingController();
  final _purchaseSettlementStatusController = TextEditingController();
  final _purchasePaidAmountController = TextEditingController();
  final _purchasePaymentModeController = TextEditingController();
  final _purchasePaidAtController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _purchaseModeController = TextEditingController();
  final _purchaseCustomerNameController = TextEditingController();
  final _purchaseCustomerPhoneController = TextEditingController();
  final _purchaseCustomerIdController = TextEditingController();
  final _purchaseCustomerAddressController = TextEditingController();
  final _purchaseReferenceController = TextEditingController();

  String _status = "Available";
  final List<XFile> _photos = [];
  final ImagePicker _picker = ImagePicker();
  String? _selectedPaymentMethod;
  String? _selectedPaymentStatus;

  final List<String> _paymentMethods = ['Cash', 'Credit Card', 'Bank Transfer', 'UPI'];
  final List<String> _paymentStatuses = ['Paid', 'Pending', 'Failed'];
  bool _saving = false;

  static const _statusOptions = ["Available", "Sold", "In Progress", "In Repair"];

@override
void dispose() {
  _nameController.dispose();
  _numberController.dispose();
  _modelYearController.dispose();
  _purchasePriceController.dispose();
  _ownersController.dispose();
  _registrationNoController.dispose();
  _rcNumberController.dispose();
  _kmsDrivenController.dispose();
  _insuranceStartDateController.dispose();
  _insuranceEndDateController.dispose();
  _rcBookStartDateController.dispose();
  _rcBookEndDateController.dispose();
  _purchaseDateController.dispose();
  _purchaseSettlementStatusController.dispose();
  _purchasePaidAmountController.dispose();
  _purchasePaymentModeController.dispose();
  _purchasePaidAtController.dispose();
  _sellingPriceController.dispose();
  _purchaseModeController.dispose();
  _purchaseCustomerNameController.dispose();
  _purchaseCustomerPhoneController.dispose();
  _purchaseCustomerIdController.dispose();
  _purchaseCustomerAddressController.dispose();
  _purchaseReferenceController.dispose();

  super.dispose();
}

Future<void> _submit() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _saving = true);

    final result = await ApiClient.addVehicle(
      vehicleName: _nameController.text.trim(),
      vehicleNumber: _numberController.text.trim(),
      modelYear: _modelYearController.text.trim(),
      status: _status,
      owners: _ownersController.text.trim(),
      registrationNo: _registrationNoController.text.trim(),
      rcNumber: _rcNumberController.text.trim(),
      kmsDriven: _kmsDrivenController.text.trim(),
      insuranceStartDate: _insuranceStartDateController.text.trim(),
      insuranceEndDate: _insuranceEndDateController.text.trim(),
      rcBookStartDate: _rcBookStartDateController.text.trim(),
      rcBookEndDate: _rcBookEndDateController.text.trim(),
      purchaseDate: _purchaseDateController.text.trim(),
      purchaseSettlementStatus: _purchaseSettlementStatusController.text.trim(),
      purchasePaidAmount: _purchasePaidAmountController.text.trim(),
      purchasePaymentMode: _purchasePaymentModeController.text.trim(),
      purchasePaidAt: _purchasePaidAtController.text.trim(),
      purchasePrice: _purchasePriceController.text.trim(),
      sellingPrice: _sellingPriceController.text.trim(),
      purchaseMode: _purchaseModeController.text.trim(),
      purchaseCustomerName: _purchaseCustomerNameController.text.trim(),
      purchaseCustomerPhone: _purchaseCustomerPhoneController.text.trim(),
      purchaseCustomerId: _purchaseCustomerIdController.text.trim(),
      purchaseCustomerAddress: _purchaseCustomerAddressController.text.trim(),
      purchaseReference: _purchaseReferenceController.text.trim(),
      photoPaths: _photos.map((f) => f.path).toList(),
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (result["success"] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vehicle added")),
      );
      Navigator.pop(context, true); // signal inventory screen to refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result["message"]?.toString() ?? "Failed to add vehicle"),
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
        title: const Text("Add Vehicle", style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _sectionCard(
              title: "Photos",
              child: _buildPhotoPicker(),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: "Vehicle Details",
              child: Column(
                children: [
                  _textField(
                    controller: _nameController,
                    label: "Vehicle Name",
                    hint: "e.g. Honda Activa",
                    required: true,
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _numberController,
                    label: "Vehicle Number",
                    hint: "TN-XX-XXXX",
                    required: true,
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _modelYearController,
                    label: "Model Year",
                    hint: "YYYY",
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _ownersController,
                    label: "Owners",
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _registrationNoController,
                    label: "Registration No",
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _rcNumberController,
                    label: "RC Number",
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    controller: _kmsDrivenController,
                    label: "KMs Driven",
                    keyboardType: TextInputType.number,
                  ),
                 const SizedBox(height: 12),
                 _sectionCard(
                  title: "Insurance Details",
                  child: Column(
                    children: [
                      _dateField(
                        controller: _insuranceStartDateController,
                        label: "Insurance Start Date",
                        ),
                        const SizedBox(height: 12),
                        _dateField(
                          controller: _insuranceEndDateController,
                          label: "Insurance End Date",
                        ),
                      ],
                    ),
                  ),
                        const SizedBox(height: 12),
                        _sectionCard(
                          title: "RC Book Details",
                          child: Column(
                            children: [
                              _dateField(
                                controller: _rcBookStartDateController,
                                label: "RC Book Start Date",
                                ),
                                const SizedBox(height: 12),
                                _dateField(
                                  controller: _rcBookEndDateController,
                                  label: "RC Book End Date",
                                  ),
                                ],
                              ),
                            ),
                const SizedBox(height: 12),
                _sectionCard(
                  title: "Finance Details",
                  child: Column(
                    children: [
                      _textField(
                        controller: _purchasePriceController,
                        label: "Purchase Price",
                        keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                        ),
                        const SizedBox(height: 12),
                        _textField(
                          controller: _sellingPriceController,
                          label: "Selling Price",
                          keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                          ),
                          const SizedBox(height: 12),
                          _dateField(
                            controller: _purchaseDateController,
                            label: "Purchase Date",
                            ),
                            const SizedBox(height: 12),
                            _dropdownField(
                              title: "Payment Status",
                              value: _selectedPaymentStatus,
                              items: _paymentStatuses,
                              onChanged: (newValue) {
                                setState(() {
                                  _selectedPaymentStatus = newValue;
                                  _purchaseSettlementStatusController.text = newValue ?? "";
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              _textField(
                                controller: _purchasePaidAmountController,
                                label: "Purchase Paid Amount",
                                keyboardType:
                                const TextInputType.numberWithOptions(decimal: true),
                                ),
                                const SizedBox(height: 12),
                                _dropdownField(
                                  title: "Payment Mode",
                                  value: _selectedPaymentMethod,
                                  items: _paymentMethods,
                                  onChanged: (newValue) {
                                    setState(() {
                                      _selectedPaymentMethod = newValue;
                                      _purchasePaymentModeController.text = newValue ?? "";
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: "Seller Information",
                        child: Column(
                          children: [
                            _textField(
                              controller: _purchaseCustomerNameController,
                              label: "Customer Name",
                              ),
                              const SizedBox(height: 12),
                              _textField(
                                controller: _purchaseCustomerPhoneController,
                                label: "Customer Phone",
                                keyboardType: TextInputType.phone,
                                ),
                                const SizedBox(height: 12),
                                _textField(
                                  controller: _purchaseCustomerIdController,
                                  label: "Customer ID",
                                ),
                                const SizedBox(height: 12),
                                _textField(
                                  controller: _purchaseCustomerAddressController,
                                  label: "Customer Address",
                                  ),
                                  const SizedBox(height: 12),
                                  _textField(
                                    controller: _purchaseReferenceController,
                                    label: "Reference",
                                    ),
                                  ],
                                ),
                              ),
                  const SizedBox(height: 12),
                  _statusDropdown(),
                ],
              ),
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
                    : const Text("Save Vehicle",
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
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

  Widget _buildPhotoPicker() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ..._photos.asMap().entries.map((entry) {
          final i = entry.key;
          final file = entry.value;
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  File(file.path),
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: -6,
                right: -6,
                child: GestureDetector(
                  onTap: () => _removePhoto(i),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.black87,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        }),
        if (_photos.length < 4)
          InkWell(
            onTap: _pickPhotos,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F2FB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: const Color(0xFFDBC7EF), style: BorderStyle.solid),
              ),
              child: const Icon(Icons.add_a_photo_outlined,
                  color: Color(0xFF3D66E0)),
            ),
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
  Future<void> _pickDate(TextEditingController controller) async {
  final DateTime? picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

if (picked != null) {
  controller.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
}
}
  Future<void> _pickPhotos() async {
    // Logic for picking photos
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });
  }

Widget _dateField({
  required TextEditingController controller,
  required String label,
}) {
  return TextFormField(
    controller: controller,
    readOnly: true,
    onTap: () => _pickDate(controller),
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: const Icon(Icons.calendar_today),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF6F2FB),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
Widget _labeledField({
  required String title,
  required TextEditingController controller,
  TextInputType? keyboardType,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF6F2FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

  Widget _statusDropdown() {
    return DropdownButtonFormField<String>(
      value: _status,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: "Status",
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF6F2FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
      items: _statusOptions
          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
          .toList(),
      onChanged: (v) => setState(() => _status = v ?? "Available"),
    );
  }
}
// Paste this helper method at the end of your class, just before the last "}"
  Widget _dropdownField({
    required String title,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 130, 
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))
          ),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: value,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF6F2FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10), 
                  borderSide: BorderSide.none
                ),
              ),
              items: items.map((String item) {
                return DropdownMenuItem<String>(value: item, child: Text(item));
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }