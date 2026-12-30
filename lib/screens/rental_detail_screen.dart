import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle_rental.dart';

class RentalDetailScreen extends StatefulWidget {
  final int rentalId;

  const RentalDetailScreen({super.key, required this.rentalId});

  @override
  State<RentalDetailScreen> createState() => _RentalDetailScreenState();
}

class _RentalDetailScreenState extends State<RentalDetailScreen> {
  bool _loading = true;
  bool _returning = false;
  String? _error;
  VehicleRental? _rental;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getRentalDetail(rentalId: widget.rentalId);

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load rental";
        _loading = false;
      });
      return;
    }

    setState(() {
      _rental = VehicleRental.fromJson(data["rental"] as Map<String, dynamic>);
      _loading = false;
    });
  }

  Future<void> _confirmReturn() async {
    final rental = _rental;
    if (rental == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Mark as Returned?",
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
            "This will mark ${rental.vehicleName} as returned and make it available again. Any overdue late fee will be calculated automatically."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Confirm Return"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _returning = true);
    final res = await ApiClient.returnRental(rentalId: rental.id);
    if (!mounted) return;
    setState(() => _returning = false);

    if (res["success"] == true) {
      _changed = true;
      final lateFee = double.tryParse(res["late_fee"]?.toString() ?? "") ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lateFee > 0
              ? "Vehicle returned. Late fee applied: ₹ ${lateFee.toStringAsFixed(2)}"
              : "Vehicle returned successfully."),
        ),
      );
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(res["message"]?.toString() ?? "Failed to return vehicle")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _changed);
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F2FB),
        appBar: AppBar(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text("Rental Detail",
              style: TextStyle(fontWeight: FontWeight.w800)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _changed),
          ),
        ),
        body: _body(brand),
      ),
    );
  }

  Widget _body(Color brand) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    final r = _rental!;
    final statusColor = r.isOverdue
        ? Colors.red
        : (r.isActive ? Colors.orange : Colors.green);
    final statusLabel =
        r.isOverdue ? "Overdue" : (r.isActive ? "Active" : "Returned");

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: brand,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.two_wheeler, color: Colors.white, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.vehicleName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  Text(r.vehicleNumber,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(statusLabel,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _card("Renter Details", Icons.person_outline, [
          _row("Name", r.customerName),
          _row("Phone", r.customerPhone),
          _row("ID", r.customerIdentifier),
          if (r.customerAddress.isNotEmpty && r.customerAddress != "-")
            _row("Address", r.customerAddress),
        ]),
        const SizedBox(height: 12),
        _card("Rental Terms", Icons.event_repeat, [
          _row("Rate", "₹ ${r.rateAmount.toStringAsFixed(2)} / ${r.rateType}"),
          _row("Duration", "${r.durationUnits.toStringAsFixed(0)} ${r.rateType == 'hourly' ? 'hr(s)' : r.rateType == 'weekly' ? 'wk(s)' : 'day(s)'}"),
          _row("Start Date", r.rentalStartDate),
          _row("Expected Return", r.rentalEndDate),
          if (r.actualReturnDate.isNotEmpty)
            _row("Actual Return", r.actualReturnDate),
        ]),
        const SizedBox(height: 12),
        _card("Charges", Icons.currency_rupee, [
          _row("Rental Amount", "₹ ${r.rentalAmount.toStringAsFixed(2)}"),
          _row("Security Deposit", "₹ ${r.securityDeposit.toStringAsFixed(2)}"),
          if (r.depositRefunded > 0)
            _row("Deposit Refunded", "₹ ${r.depositRefunded.toStringAsFixed(2)}"),
          if (r.lateFee > 0)
            _row("Late Fee", "₹ ${r.lateFee.toStringAsFixed(2)}"),
          if (r.extraCharges > 0)
            _row("Extra Charges", "₹ ${r.extraCharges.toStringAsFixed(2)}"),
          _row("Discount", "- ₹ ${r.discountAmount.toStringAsFixed(2)}"),
          _row("GST", "₹ ${r.gstAmount.toStringAsFixed(2)} (${r.gstPercent.toStringAsFixed(1)}%)"),
          _row("Advance Paid", "₹ ${r.advanceAmount.toStringAsFixed(2)}"),
          const Divider(),
          _row("Total Amount", "₹ ${r.totalAmount.toStringAsFixed(2)}", bold: true),
          _row("Payment Method", r.paymentMethod),
        ]),
        const SizedBox(height: 20),
        if (r.isActive)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _returning ? null : _confirmReturn,
              icon: _returning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.assignment_return),
              label: Text(_returning ? "Processing..." : "Mark as Returned"),
              style: ElevatedButton.styleFrom(
                backgroundColor: brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(String title, IconData icon, List<Widget> children) {
    final brand = const Color(AppConstants.brandPurple);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E2F2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: brand),
          const SizedBox(width: 8),
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Color(0xFF1F1233))),
        ]),
        const SizedBox(height: 10),
        ...children,
      ]),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label,
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ),
          Expanded(
            flex: 3,
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
