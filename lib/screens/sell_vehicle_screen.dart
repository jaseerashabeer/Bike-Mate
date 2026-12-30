import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../constants.dart';
import '../app_mode.dart';

/// Handles both flows depending on AppMode.isRental:
///  - Sale mode  -> "Sell" this vehicle to a customer (one-time sale).
///  - Rental mode -> "Rent Out" this vehicle to a customer for a period.
class SellVehicleScreen extends StatefulWidget {
  final int vehicleId;
  final String vehicleName;
  final String vehicleNumber;
  final double purchasePrice;
  final double repairCost;

  const SellVehicleScreen({
    super.key,
    required this.vehicleId,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.purchasePrice,
    required this.repairCost,
  });

  @override
  State<SellVehicleScreen> createState() => _SellVehicleScreenState();
}

class _SellVehicleScreenState extends State<SellVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  bool get _isRental => AppMode.isRental.value;

  // Customer
  final _nameCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _idCtrl      = TextEditingController();
  final _addressCtrl = TextEditingController();

  // Sale pricing
  final _sellPriceCtrl = TextEditingController();
  final _discountCtrl  = TextEditingController();
  final _gstCtrl       = TextEditingController();
  final _advanceCtrl   = TextEditingController();

  // Rental terms
  final _rateAmountCtrl   = TextEditingController();
  final _durationCtrl     = TextEditingController(text: "1");
  final _depositCtrl      = TextEditingController();
  String _rateType = "daily"; // hourly | daily | weekly
  DateTime? _rentalStartDate;
  DateTime? _rentalEndDate;

  String _paymentMethod = "Cash";
  DateTime? _deliveryDate;
  bool _saving = false;

  static const _paymentMethods = ["Cash", "UPI", "Bank", "GPay", "Card"];
  static const _rateTypes = ["hourly", "daily", "weekly"];

  @override
  void initState() {
    super.initState();
    // Explicitly clear everything so this screen is always fresh,
    // even if Flutter ever reuses a route or state.
    _resetForm();
    _rentalStartDate = DateTime.now();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _idCtrl.dispose();
    _addressCtrl.dispose();
    _sellPriceCtrl.dispose();
    _discountCtrl.dispose();
    _gstCtrl.dispose();
    _advanceCtrl.dispose();
    _rateAmountCtrl.dispose();
    _durationCtrl.dispose();
    _depositCtrl.dispose();
    super.dispose();
  }

  void _resetForm() {
    _nameCtrl.clear();
    _phoneCtrl.clear();
    _idCtrl.clear();
    _addressCtrl.clear();
    _sellPriceCtrl.clear();
    _discountCtrl.clear();
    _gstCtrl.clear();
    _advanceCtrl.clear();
    _rateAmountCtrl.clear();
    _durationCtrl.text = "1";
    _depositCtrl.clear();
    _paymentMethod = "Cash";
    _rateType = "daily";
    _deliveryDate = null;
    _rentalStartDate = DateTime.now();
    _rentalEndDate = null;
    if (mounted) setState(() {});
  }

  double _money(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  // -- Sale totals --
  double get _subtotal => _money(_sellPriceCtrl) + widget.repairCost;
  double get _gstAmt   => (_subtotal * _money(_gstCtrl) / 100);
  double get _total    => (_subtotal + _gstAmt - _money(_discountCtrl) - _money(_advanceCtrl)).clamp(0, double.infinity);

  // -- Rental totals --
  double get _rentalAmount => _money(_rateAmountCtrl) * _money(_durationCtrl);
  double get _rentalGstAmt => (_rentalAmount * _money(_gstCtrl) / 100);
  double get _rentalTotal  => (_rentalAmount + _rentalGstAmt - _money(_discountCtrl) - _money(_advanceCtrl)).clamp(0, double.infinity);

  String _fmt(double v) => "₹ ${v.toStringAsFixed(2)}";
  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String get _durationUnitLabel {
    switch (_rateType) {
      case "hourly":
        return "Hours";
      case "weekly":
        return "Weeks";
      default:
        return "Days";
    }
  }

  Future<void> _pickDelivery() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _deliveryDate = picked);
  }

  Future<void> _pickRentalDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_rentalStartDate ?? now)
        : (_rentalEndDate ?? _rentalStartDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _rentalStartDate = picked;
      } else {
        _rentalEndDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final res = _isRental
        ? await ApiClient.rentVehicle(
            vehicleId:          widget.vehicleId,
            customerName:       _nameCtrl.text.trim(),
            customerPhone:      _phoneCtrl.text.trim(),
            customerIdentifier: _idCtrl.text.trim(),
            customerAddress:    _addressCtrl.text.trim(),
            rateType:           _rateType,
            rateAmount:         _money(_rateAmountCtrl),
            durationUnits:      _money(_durationCtrl),
            rentalStartDate:    _rentalStartDate != null ? _fmtDate(_rentalStartDate!) : "",
            rentalEndDate:      _rentalEndDate != null ? _fmtDate(_rentalEndDate!) : "",
            securityDeposit:    _money(_depositCtrl),
            discountAmount:     _money(_discountCtrl),
            gstPercent:         _money(_gstCtrl),
            advanceAmount:      _money(_advanceCtrl),
            paymentMethod:      _paymentMethod,
          )
        : await ApiClient.sellVehicle(
            vehicleId:          widget.vehicleId,
            customerName:       _nameCtrl.text.trim(),
            customerPhone:      _phoneCtrl.text.trim(),
            customerIdentifier: _idCtrl.text.trim(),
            customerAddress:    _addressCtrl.text.trim(),
            sellingPrice:       _money(_sellPriceCtrl),
            discountAmount:     _money(_discountCtrl),
            gstPercent:         _money(_gstCtrl),
            advanceAmount:      _money(_advanceCtrl),
            paymentMethod:      _paymentMethod,
            deliveryDate:       _deliveryDate != null ? _fmtDate(_deliveryDate!) : "",
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (res["success"] == true) {
      final code = _isRental
          ? (res["rental_code"]?.toString() ?? "")
          : (res["sale_code"]?.toString() ?? "");
      final total = double.tryParse(res["total_amount"]?.toString() ?? "") ??
          (_isRental ? _rentalTotal : _total);

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: Text(_isRental ? "Rental Recorded ✓" : "Sale Recorded ✓",
              style: const TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("${_isRental ? "Rental" : "Sale"} Code: $code",
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text("Total Amount: ₹ ${total.toStringAsFixed(2)}"),
              const SizedBox(height: 6),
              Text(_isRental
                  ? "${widget.vehicleName} has been marked as Rented."
                  : "${widget.vehicleName} has been marked as Sold."),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context, true); // return to detail, signal change
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );

      // Reset form so it doesn't carry data if the user somehow reopens
      // this same route instance later.
      _resetForm();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(res["message"]?.toString() ??
                "Failed to record ${_isRental ? "rental" : "sale"}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);
    final isRental = _isRental;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F2FB),
      appBar: AppBar(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
            "${isRental ? "Rent Out" : "Sell"} — ${widget.vehicleName}",
            style: const TextStyle(fontWeight: FontWeight.w800),
            overflow: TextOverflow.ellipsis),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
          children: [
            // vehicle summary chip
            _vehicleSummary(),
            const SizedBox(height: 12),

            // customer info
            _card(
              title: isRental ? "Renter Details" : "Customer Details",
              icon: Icons.person_outline,
              child: Column(children: [
                _field(_nameCtrl,    "${isRental ? "Renter" : "Customer"} Name *", required: true),
                const SizedBox(height: 10),
                _field(_phoneCtrl,   "Phone Number *",
                    required: true, keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                _field(_idCtrl,      "${isRental ? "Renter" : "Customer"} ID / Aadhaar *", required: true),
                const SizedBox(height: 10),
                _field(_addressCtrl, "Address",
                    maxLines: 2, keyboardType: TextInputType.streetAddress),
              ]),
            ),
            const SizedBox(height: 12),

            if (isRental) ...[
              _card(
                title: "Rental Terms",
                icon: Icons.event_repeat,
                child: Column(children: [
                  DropdownButtonFormField<String>(
                    value: _rateType,
                    isExpanded: true,
                    decoration: _inputDec("Rate Type"),
                    items: _rateTypes
                        .map((m) => DropdownMenuItem(
                            value: m, child: Text(m[0].toUpperCase() + m.substring(1))))
                        .toList(),
                    onChanged: (v) => setState(() => _rateType = v ?? "daily"),
                  ),
                  const SizedBox(height: 10),
                  _moneyField(_rateAmountCtrl,
                      "Rate per ${_rateType == 'hourly' ? 'Hour' : _rateType == 'weekly' ? 'Week' : 'Day'} *",
                      required: true),
                  const SizedBox(height: 10),
                  _moneyField(_durationCtrl, "Duration ($_durationUnitLabel) *", required: true),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _pickRentalDate(isStart: true),
                    borderRadius: BorderRadius.circular(10),
                    child: _dateBox(
                      "Start: ${_rentalStartDate != null ? _fmtDate(_rentalStartDate!) : 'Today'}",
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _pickRentalDate(isStart: false),
                    borderRadius: BorderRadius.circular(10),
                    child: _dateBox(
                      _rentalEndDate != null
                          ? "Expected Return: ${_fmtDate(_rentalEndDate!)}"
                          : "Expected Return Date (auto if left blank)",
                      isSet: _rentalEndDate != null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _moneyField(_depositCtrl, "Security Deposit"),
                ]),
              ),
              const SizedBox(height: 12),
            ],

            // pricing
            _card(
              title: isRental ? "Charges" : "Pricing",
              icon: Icons.currency_rupee,
              child: Column(children: [
                if (!isRental) ...[
                  _moneyField(_sellPriceCtrl, "Selling Price *", required: true),
                  const SizedBox(height: 10),
                  _readonlyRow("Repair / Expense", _fmt(widget.repairCost)),
                  const SizedBox(height: 10),
                ],
                _moneyField(_discountCtrl, "Discount"),
                const SizedBox(height: 10),
                _moneyField(_gstCtrl, "GST %"),
                const SizedBox(height: 10),
                _moneyField(_advanceCtrl, "Advance Amount"),
                const SizedBox(height: 14),
                _summaryTable(),
              ]),
            ),
            const SizedBox(height: 12),

            // payment + delivery
            _card(
              title: isRental ? "Payment" : "Payment & Delivery",
              icon: Icons.payment_outlined,
              child: Column(children: [
                DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  isExpanded: true,
                  decoration: _inputDec("Payment Method"),
                  items: _paymentMethods
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _paymentMethod = v ?? "Cash"),
                ),
                if (!isRental) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _pickDelivery,
                    borderRadius: BorderRadius.circular(10),
                    child: _dateBox(
                      _deliveryDate != null
                          ? "Delivery: ${_fmtDate(_deliveryDate!)}"
                          : "Delivery Date (optional)",
                      isSet: _deliveryDate != null,
                    ),
                  ),
                ],
              ]),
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
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(isRental ? "Confirm Rental" : "Confirm Sale",
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── helpers ──────────────────────────────────────────────────────────────

  Widget _vehicleSummary() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(AppConstants.brandPurple),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        const Icon(Icons.two_wheeler, color: Colors.white, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.vehicleName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
                Text(widget.vehicleNumber,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Text("Purchase",
              style: TextStyle(color: Colors.white60, fontSize: 11)),
          Text(_fmt(widget.purchasePrice),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }

  Widget _dateBox(String text, {bool isSet = true}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F2FB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        const Icon(Icons.calendar_today, size: 16, color: Colors.black54),
        const SizedBox(width: 10),
        Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            color: isSet ? Colors.black87 : Colors.black45,
          ),
        ),
      ]),
    );
  }

  Widget _summaryTable() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _sellPriceCtrl,
        _discountCtrl,
        _gstCtrl,
        _advanceCtrl,
        _rateAmountCtrl,
        _durationCtrl,
      ]),
      builder: (_, __) {
        final rows = _isRental
            ? [
                ["Rental Amount", _fmt(_rentalAmount)],
                ["Discount", "- ${_fmt(_money(_discountCtrl))}"],
                ["GST (${_money(_gstCtrl).toStringAsFixed(1)}%)", _fmt(_rentalGstAmt)],
                ["Advance", "- ${_fmt(_money(_advanceCtrl))}"],
              ]
            : [
                ["Subtotal", _fmt(_subtotal)],
                ["Discount", "- ${_fmt(_money(_discountCtrl))}"],
                ["GST (${_money(_gstCtrl).toStringAsFixed(1)}%)", _fmt(_gstAmt)],
                ["Advance", "- ${_fmt(_money(_advanceCtrl))}"],
              ];
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF6F2FB),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              ...rows.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    child: Row(children: [
                      Expanded(
                          child: Text(r[0],
                              style: const TextStyle(fontSize: 13))),
                      Text(r[1],
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ]),
                  )),
              const Divider(height: 1, thickness: 1),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  const Expanded(
                      child: Text("Total Amount",
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14))),
                  Text(_fmt(_isRental ? _rentalTotal : _total),
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: const Color(AppConstants.brandPurple))),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E2F2)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon,
              size: 18, color: const Color(AppConstants.brandPurple)),
          const SizedBox(width: 8),
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Color(0xFF1F1233))),
        ]),
        const SizedBox(height: 12),
        child,
      ]),
    );
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF6F2FB),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
      );

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: _inputDec(label),
      validator: required
          ? (v) =>
              (v == null || v.trim().isEmpty) ? "$label is required" : null
          : null,
    );
  }

  Widget _moneyField(TextEditingController ctrl, String label,
      {bool required = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
      decoration: _inputDec(label),
      onChanged: (_) => setState(() {}),
      validator: required
          ? (v) {
              if (v == null || v.trim().isEmpty)
                return "$label is required";
              final d = double.tryParse(v.trim());
              if (d == null || d < 0) return "Enter a valid amount";
              return null;
            }
          : null,
    );
  }

  Widget _readonlyRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F2FB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        Expanded(
          child: Text(label,
              style: const TextStyle(
                  fontSize: 13.5, color: Colors.black54)),
        ),
        Text(value,
            style: const TextStyle(
                fontSize: 13.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
