import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle_sale.dart';

class SaleDetailScreen extends StatefulWidget {
  final int saleId;

  const SaleDetailScreen({super.key, required this.saleId});

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  bool _loading = true;
  String? _error;
  VehicleSale? _sale;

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

final data = await ApiClient.getSaleDetail(saleId: widget.saleId);
    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load sale";
        _loading = false;
      });
      return;
    }

    setState(() {
      _sale = VehicleSale.fromJson(data["sale"] as Map<String, dynamic>);
      _loading = false;
    });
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
        title: const Text("Sale Details",
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _load, child: const Text("Retry")),
            ],
          ),
        ),
      );
    }

    final s = _sale!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _sectionCard(
          title: "Photos",
          child: _buildPhotos(s.galleryImages),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: "Vehicle Details",
          child: Column(
            children: [
              _readField("Vehicle Name", s.vehicleName),
              const SizedBox(height: 12),
              _readField("Vehicle Number", s.vehicleNumber),
              const SizedBox(height: 12),
              _readField("Model Year", s.modelYear),
              const SizedBox(height: 12),
              _readField("Registration No", s.registrationNo),
              const SizedBox(height: 12),
              _readField("Purchase Price",
                  "\u20B9 ${s.purchasePrice.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField(
                  "Repair Cost", "\u20B9 ${s.repairCost.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField("Status", "Sold"),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: "Buyer Details",
          child: Column(
            children: [
              _readField("Buyer Name", s.customerName),
              const SizedBox(height: 12),
              _readField("Phone", s.customerPhone),
              const SizedBox(height: 12),
              _readField("ID Number", s.customerIdentifier),
              const SizedBox(height: 12),
              _readField("Address", s.customerAddress),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: "Sale & Payment Details",
          child: Column(
            children: [
              _readField("Sale Code", s.saleCode),
              const SizedBox(height: 12),
              _readField("Selling Price",
                  "\u20B9 ${s.sellingPrice.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField("Discount",
                  "\u20B9 ${s.discountAmount.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField("GST", "${s.gstPercent.toStringAsFixed(1)}% "
                  "(\u20B9 ${s.gstAmount.toStringAsFixed(2)})"),
              const SizedBox(height: 12),
              _readField("Advance Paid",
                  "\u20B9 ${s.advanceAmount.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField(
                  "Total Amount", "\u20B9 ${s.totalAmount.toStringAsFixed(2)}"),
              const SizedBox(height: 12),
              _readField("Payment Method", s.paymentMethod),
              const SizedBox(height: 12),
              _readField(
                  "Delivery Date", s.deliveryDate.isEmpty ? "-" : s.deliveryDate),
              const SizedBox(height: 12),
              _readField("Sold On", s.createdAt.isEmpty ? "-" : s.createdAt),
            ],
          ),
        ),
      ],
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

  Widget _buildPhotos(List<String> images) {
    if (images.isEmpty) {
      return Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: const Color(0xFFF6F2FB),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(
          child: Text(
            "BIKE\nIMG",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 11,
              color: Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: images
          .map(
            (url) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                url,
                width: 84,
                height: 84,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, st) => Container(
                  width: 84,
                  height: 84,
                  color: const Color(0xFFF6F2FB),
                  child: const Icon(Icons.broken_image_outlined,
                      color: Color(0xFF64748B)),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  /// Read-only field styled the same as the Add Vehicle form's inputs,
  /// but disabled since this screen only displays the saved sale.
  Widget _readField(String label, String value) {
    return TextFormField(
      initialValue: value,
      readOnly: true,
      enabled: false,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF6F2FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
      style: const TextStyle(color: Color(0xFF1F1233)),
    );
  }
}