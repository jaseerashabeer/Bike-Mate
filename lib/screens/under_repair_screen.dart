import 'dart:async';
import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle.dart';
import '../widgets/vehicle_card.dart';
import 'add_repair_screen.dart';
import 'add_vehicle_screen.dart';
import 'sale_detail_screen.dart';
import 'sell_vehicle_screen.dart';
import 'vehicle_detail_screen.dart';

class UnderRepairScreen extends StatefulWidget {
  final bool filterTodayOnly;
  final String initialSearch;

  const UnderRepairScreen({
    super.key,
    this.filterTodayOnly = false,
    this.initialSearch = "",
  });

  @override
  State<UnderRepairScreen> createState() => _UnderRepairScreenState();
}

class _UnderRepairScreenState extends State<UnderRepairScreen> {
  final TextEditingController _searchController = TextEditingController();
  final String _status = "in_repair";

  DateTime? _fromDate;
  DateTime? _toDate;
  String? _activeQuickRange;
  Timer? _debounce;

  bool _loading = true;
  String? _error;
  List<Vehicle> _vehicles = [];

  static const _statusOptions = [
    {"value": "in_repair", "label": "In Repair"},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSearch.isNotEmpty) {
      _searchController.text = widget.initialSearch;
    }
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _resetFiltersAndLoad() {
    setState(() {
      _searchController.clear();
      _fromDate = null;
      _toDate = null;
      _activeQuickRange = null;
    });
    _load();
  }

  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-"
      "${d.month.toString().padLeft(2, '0')}-"
      "${d.day.toString().padLeft(2, '0')}";

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getInventory(
      tab: "vehicles",
      status: "in_repair",
      search: _searchController.text.trim(),
      fromDate: _fromDate != null ? _fmtDate(_fromDate!) : "",
      toDate: _toDate != null ? _fmtDate(_toDate!) : "",
    );

    debugPrint("TAB = vehicles");
    debugPrint(data.toString());

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load repair vehicles";
        _vehicles = [];
        _loading = false;
      });
      return;
    }

    final list = (data["vehicles"] as List? ?? [])
        .map((e) => Vehicle.fromJson(e as Map<String, dynamic>))
        .toList();

    setState(() {
      _vehicles = list;
      _loading = false;
    });
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final brand = const Color(AppConstants.brandPurple);

    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: brand,
            onPrimary: Colors.white,
            onSurface: Colors.black87,
          ),
        ),
        child: child!,
      ),
    );

    if (picked == null) return;

    setState(() {
      _activeQuickRange = null;
      if (isFrom) {
        _fromDate = picked;
      } else {
        _toDate = picked;
      }
    });

    _load();
  }

  void _applyQuickRange(String range) {
    final now = DateTime.now();
    DateTime from;

    switch (range) {
      case "today":
        from = DateTime(now.year, now.month, now.day);
        break;
      case "week":
        from = now.subtract(const Duration(days: 7));
        break;
      case "month":
        from = DateTime(now.year, now.month - 1, now.day);
        break;
      case "year":
        from = DateTime(now.year - 1, now.month, now.day);
        break;
      default:
        from = now;
    }

    setState(() {
      _activeQuickRange = range;
      _fromDate = from;
      _toDate = now;
    });

    _load();
  }

  bool get _hasActiveFilters =>
      _searchController.text.isNotEmpty || _fromDate != null || _toDate != null;

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);

    return Scaffold(
      backgroundColor: const Color(0xFFF0ECF7),
      body: RefreshIndicator(
        color: brand,
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            _buildSliverAppBar(brand),
            SliverToBoxAdapter(
              child: _buildFilterBar(brand),
            ),
            _buildSliverList(brand),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brand,
        onPressed: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
          );
          if (added == true) {
            _load();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "Add Vehicle",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(Color brand) {
    return SliverAppBar(
      backgroundColor: const Color(0xFF4A148C),
      foregroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      expandedHeight: 130,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(start: 20, bottom: 20),
        title: const Text(
          "Under Repair",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: Colors.white,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF7B1FA2),
                Color(0xFF512DA8),
                Color(0xFF311B92),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(Color brand) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: brand.withOpacity(0.09),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: brand.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(Icons.tune_rounded, size: 12, color: brand),
              ),
              const SizedBox(width: 6),
              const Text(
                "Filters",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              if (!_loading && _error == null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: brand.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${_vehicles.length} ${_vehicles.length == 1 ? 'item' : 'items'}",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: brand,
                    ),
                  ),
                ),
              if (_hasActiveFilters)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: GestureDetector(
                    onTap: _resetFiltersAndLoad,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.close_rounded, size: 10, color: Colors.red.shade400),
                          const SizedBox(width: 3),
                          Text(
                            "Clear",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(flex: 5, child: _searchField(brand)),
              const SizedBox(width: 6),
              SizedBox(width: 100, child: _inlineDropdown(brand)),
              const SizedBox(width: 6),
              SizedBox(
                width: 68,
                child: _compactDateField(
                  label: "From",
                  value: _fromDate,
                  onTap: () => _pickDate(isFrom: true),
                  brand: brand,
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 68,
                child: _compactDateField(
                  label: "To",
                  value: _toDate,
                  onTap: () => _pickDate(isFrom: false),
                  brand: brand,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniChip("Today", "today", brand),
              const SizedBox(width: 6),
              _miniChip("Week", "week", brand),
              const SizedBox(width: 6),
              _miniChip("Month", "month", brand),
              const SizedBox(width: 6),
              _miniChip("Year", "year", brand),
            ],
          ),
        ],
      ),
    );
  }

  Widget _searchField(Color brand) {
    return SizedBox(
      height: 34,
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: "Search...",
          prefixIcon: Icon(Icons.search_rounded, color: brand, size: 16),
          prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          filled: true,
          fillColor: const Color(0xFFF4F1F8),
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _inlineDropdown(Color brand) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1F8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: brand, size: 14),
          items: _statusOptions.map((o) {
            return DropdownMenuItem(
              value: o["value"],
              child: Row(
                children: [
                  const Icon(Icons.build_rounded, size: 12, color: Color(0xFFD9534F)),
                  const SizedBox(width: 4),
                  Text(o["label"]!, style: const TextStyle(fontSize: 11.5)),
                ],
              ),
            );
          }).toList(),
          onChanged: (_) {},
        ),
      ),
    );
  }

  Widget _compactDateField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    required Color brand,
  }) {
    final hasValue = value != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: hasValue ? brand.withOpacity(0.08) : const Color(0xFFF4F1F8),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_month_rounded,
              size: 12,
              color: hasValue ? brand : Colors.black45,
            ),
            const SizedBox(width: 3),
            Text(
              hasValue ? "${value.day}/${value.month}" : label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: hasValue ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String label, String key, Color brand) {
    final active = _activeQuickRange == key;

    return Expanded(
      child: GestureDetector(
        onTap: () => _applyQuickRange(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? brand : const Color(0xFFF4F1F8),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliverList(Color brand) {
    if (_loading) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator(color: brand)),
      );
    }

    if (_error != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _load, child: const Text("Retry")),
            ],
          ),
        ),
      );
    }

    if (_vehicles.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.build_circle_rounded, size: 60, color: brand.withOpacity(0.5)),
              const SizedBox(height: 16),
              const Text(
                "No vehicles under repair",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                "Repair vehicles will appear here",
                style: TextStyle(color: Colors.black.withOpacity(0.45)),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildCard(Vehicle v) {
      return VehicleCard(
        vehicle: v,
        isSoldTab: false,
        onView: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => VehicleDetailScreen(vehicle: v)),
          );
        },
        onSell: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SellVehicleScreen(
                vehicleId: v.id,
                vehicleName: v.vehicleName,
                vehicleNumber: v.vehicleNumber,
                purchasePrice: v.purchasePrice,
                repairCost: v.repairCost,
              ),
            ),
          );
          if (result == true) _load();
        },
        onAddRepair: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddRepairScreen(
                vehicleId: v.id,
                vehicleDisplayName: "${v.vehicleName} (${v.vehicleNumber})",
              ),
            ),
          );
          if (result == true) _load();
        },
        onShare: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Share coming soon")),
          );
        },
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
      sliver: SliverToBoxAdapter(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            int columns = (width / 190).floor().clamp(2, 5);
            const spacing = 10.0;
            final cardWidth = (width - spacing * (columns - 1)) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: _vehicles.map((v) {
                return SizedBox(width: cardWidth, child: buildCard(v));
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}