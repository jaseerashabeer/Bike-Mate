import 'dart:async';
import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle_rental.dart';
import 'rental_detail_screen.dart';

class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _statusFilter = ""; // "" | active | returned

  bool _loading = true;
  String? _error;
  List<VehicleRental> _rentals = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getRentals(
      search: _searchController.text.trim(),
      status: _statusFilter,
    );

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load rentals";
        _rentals = [];
        _loading = false;
      });
      return;
    }

    final list = (data["rentals"] as List? ?? [])
        .map((e) => VehicleRental.fromJson(e as Map<String, dynamic>))
        .toList();

    setState(() {
      _rentals = list;
      _loading = false;
    });
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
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
        title: const Text("Rentals",
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: "Search vehicle, renter, phone...",
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE7E2F2)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _filterChip("All", ""),
                const SizedBox(width: 8),
                _filterChip("Active", "active"),
                const SizedBox(width: 8),
                _filterChip("Returned", "returned"),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _body(brand)),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _statusFilter == value;
    final brand = const Color(AppConstants.brandPurple);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: brand,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      backgroundColor: Colors.white,
      onSelected: (_) {
        setState(() => _statusFilter = value);
        _load();
      },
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
    if (_rentals.isEmpty) {
      return const Center(
        child: Text("No rentals found.",
            style: TextStyle(color: Colors.black45)),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        itemCount: _rentals.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _rentalCard(_rentals[i], brand),
      ),
    );
  }

  Widget _rentalCard(VehicleRental r, Color brand) {
    final statusColor = r.isOverdue
        ? Colors.red
        : (r.isActive ? Colors.orange : Colors.green);
    final statusLabel = r.isOverdue
        ? "Overdue"
        : (r.isActive ? "Active" : "Returned");

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RentalDetailScreen(rentalId: r.id),
          ),
        );
        if (changed == true) _load();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE7E2F2)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: brand.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.two_wheeler, color: brand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.vehicleName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14),
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text("${r.customerName} · ${r.vehicleNumber}",
                      style: const TextStyle(
                          color: Colors.black54, fontSize: 12.5),
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                      "${r.rentalStartDate} → ${r.rentalEndDate.isNotEmpty ? r.rentalEndDate : '-'}",
                      style: const TextStyle(
                          color: Colors.black38, fontSize: 11.5)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11)),
                ),
                const SizedBox(height: 6),
                Text("₹ ${r.totalAmount.toStringAsFixed(0)}",
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
