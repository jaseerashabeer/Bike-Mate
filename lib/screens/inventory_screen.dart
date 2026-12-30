import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle.dart';
import '../widgets/vehicle_card.dart';
import 'add_vehicle_screen.dart';
import 'sell_vehicle_screen.dart';
import 'sale_detail_screen.dart';
import 'vehicle_detail_screen.dart';

class InventoryScreen extends StatefulWidget {
  final String initialSearch;

  const InventoryScreen({super.key, this.initialSearch = ""});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _searchController = TextEditingController();
  String _status = "";
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _activeQuickRange;

  Timer? _debounce;

  bool _loading = true;
  String? _error;
  List<Vehicle> _vehicles = [];

  static const _statusOptions = [
    {"value": "", "label": "All Status"},
    {"value": "available", "label": "Available"},
    {"value": "sold", "label": "Sold"},
    {"value": "in_progress", "label": "In Progress"},
    {"value": "in_repair", "label": "In Repair"},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) _resetFiltersAndLoad();
    });
    if (widget.initialSearch.isNotEmpty) {
      _searchController.text = widget.initialSearch;
    }
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _currentTab => _tabController.index == 0 ? "vehicles" : "sold";

  void _resetFiltersAndLoad() {
    setState(() {
      _status = "";
      _searchController.clear();
      _fromDate = null;
      _toDate = null;
      _activeQuickRange = null;
    });
    _load();
  }

  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _fmtDateDisplay(DateTime d) =>
      "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}";

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getInventory(
      tab: _currentTab,
      status: _status,
      search: _searchController.text.trim(),
      fromDate: _fromDate != null ? _fmtDate(_fromDate!) : "",
      toDate: _toDate != null ? _fmtDate(_toDate!) : "",
    );

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load inventory";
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
      _status.isNotEmpty ||
      _searchController.text.isNotEmpty ||
      _fromDate != null ||
      _toDate != null;

  void _placeholder(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("$label screen coming soon"),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1F1B24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  IconData _statusIcon(String value) {
    switch (value) {
      case "available":
        return Icons.check_circle_rounded;
      case "sold":
        return Icons.sell_rounded;
      case "in_progress":
        return Icons.hourglass_bottom_rounded;
      case "in_repair":
        return Icons.build_rounded;
      default:
        return Icons.apps_rounded;
    }
  }

  Color _statusColor(String value) {
    switch (value) {
      case "available":
        return const Color(0xFF2E9E5B);
      case "sold":
        return const Color(AppConstants.brandPurple);
      case "in_progress":
        return const Color(0xFFE0A429);
      case "in_repair":
        return const Color(0xFFD9534F);
      default:
        return Colors.black45;
    }
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────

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
            SliverToBoxAdapter(child: _buildFilterBar(brand)),
            _buildSliverList(brand),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brand,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onPressed: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
          );
          if (added == true) _load();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "Add Vehicle",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  // ─── SLIVER APP BAR ───────────────────────────────────────────────────────

  Widget _buildSliverAppBar(Color brand) {
    return SliverAppBar(
      backgroundColor: const Color(0xFF4A148C),
      foregroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      floating: false,
      snap: false,
      expandedHeight: 130,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(start: 20, bottom: 62),
        title: const Text(
          "Inventory",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF7B1FA2),
                    Color(0xFF512DA8),
                    Color(0xFF311B92),
                  ],
                  stops: [0.0, 0.55, 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Positioned(
              right: -50,
              top: -50,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -30,
              bottom: 10,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 12,
              child: Icon(
                Icons.directions_car_filled_rounded,
                size: 82,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 1.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.white.withOpacity(0.20),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.18), width: 1),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: const Color(AppConstants.brandPurple),
            unselectedLabelColor: Colors.white,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(
                height: 40,
                icon: Icon(Icons.directions_car_filled_rounded, size: 17),
                text: "Vehicles",
              ),
              Tab(
                height: 40,
                icon: Icon(Icons.sell_rounded, size: 17),
                text: "Sold Out",
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FILTER BAR ───────────────────────────────────────────────────────────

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
          // ── Header row ────────────────────────────────────────────────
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
              if (_hasActiveFilters) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _resetFiltersAndLoad,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.close_rounded,
                            size: 10, color: Colors.red.shade400),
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
              ],
            ],
          ),
          const SizedBox(height: 8),

          // ── SINGLE LINE: Search | Status | From | To ──────────────────
          Row(
            children: [
              // Search
              Expanded(
                flex: 5,
                child: _searchField(brand),
              ),
              const SizedBox(width: 6),
              // Status — Vehicles tab only
              if (_tabController.index == 0) ...[
                SizedBox(
                  width: 100,
                  child: _inlineDropdown(brand),
                ),
                const SizedBox(width: 6),
              ],
              // From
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
              // To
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

          // ── Quick chips row ───────────────────────────────────────────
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

  // ─── Search field ─────────────────────────────────────────────────────────

  Widget _searchField(Color brand) {
    return SizedBox(
      height: 34,
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: "Search...",
          hintStyle:
              TextStyle(color: Colors.black.withOpacity(0.35), fontSize: 12),
          prefixIcon: Icon(Icons.search_rounded, color: brand, size: 16),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 32, minHeight: 32),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _load();
                  },
                  child: const Icon(Icons.close_rounded,
                      size: 14, color: Colors.black45),
                )
              : null,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 28, minHeight: 28),
          filled: true,
          fillColor: const Color(0xFFF4F1F8),
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: brand.withOpacity(0.45), width: 1.2),
          ),
        ),
      ),
    );
  }

  // ─── Status dropdown ──────────────────────────────────────────────────────

  Widget _inlineDropdown(Color brand) {
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1F8),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          isExpanded: true,
          icon:
              Icon(Icons.keyboard_arrow_down_rounded, color: brand, size: 14),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          items: _statusOptions
              .map(
                (o) => DropdownMenuItem(
                  value: o["value"],
                  child: Row(
                    children: [
                      Icon(
                        _statusIcon(o["value"]!),
                        size: 11,
                        color: _statusColor(o["value"]!),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          o["label"]!,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            setState(() => _status = v ?? "");
            _load();
          },
        ),
      ),
    );
  }

  // ─── Compact date field ───────────────────────────────────────────────────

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
          color:
              hasValue ? brand.withOpacity(0.08) : const Color(0xFFF4F1F8),
          borderRadius: BorderRadius.circular(10),
          border: hasValue
              ? Border.all(color: brand.withOpacity(0.30), width: 1)
              : null,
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
            Flexible(
              child: Text(
                // Show short format when value selected
                hasValue
                    ? "${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}"
                    : label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: hasValue ? Colors.black87 : Colors.black45,
                  fontWeight:
                      hasValue ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Mini quick chip ──────────────────────────────────────────────────────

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
            boxShadow: active
                ? [
                    BoxShadow(
                      color: brand.withOpacity(0.28),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.black87,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }

 // ─── SLIVER LIST ──────────────────────────────────────────────────────────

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
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.error_outline_rounded,
                      size: 42, color: Colors.redAccent.withOpacity(0.8)),
                ),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text("Retry",
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            ),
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
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: brand.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _tabController.index == 0
                      ? Icons.inventory_2_rounded
                      : Icons.sell_rounded,
                  size: 48,
                  color: brand.withOpacity(0.55),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _tabController.index == 0
                    ? "No vehicles yet."
                    : "No sold vehicles yet.",
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _tabController.index == 0
                    ? "Tap \"Add Vehicle\" to get started"
                    : "Sold vehicles will show up here",
                style: TextStyle(
                    color: Colors.black.withOpacity(0.4), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    final isSoldTab = _tabController.index == 1;

    Widget buildCard(Vehicle v) {
      return VehicleCard(
        vehicle: v,
        isSoldTab: isSoldTab,

        onView: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VehicleDetailScreen(
                vehicle: v,
              ),
            ),
          );
        },

        onSell: () async {
          if (isSoldTab) {
            if (v.saleId != null) {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SaleDetailScreen(
                    saleId: v.saleId!,
                  ),
                ),
              );
            } else {
              _placeholder("Sale detail");
            }
          } else {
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

            if (result == true) {
              _load();
            }
          }
        },

        onAddRepair: () {
          _placeholder("Add repair");
        },

        onShare: () {
          final link = "${AppConstants.baseUrl}/inventory/${v.id}/edit?mode=view";
          // Hands off to the phone's own share sheet — shows whatever
          // apps the person actually has installed, with their real
          // icons, same as Instagram/WhatsApp's share button does.
          // No app list to maintain on our side.
          Share.share(
            "Check out ${v.vehicleName} (${v.vehicleNumber}) — ${v.status}\n$link",
            subject: "${v.vehicleName} (${v.vehicleNumber})",
          );
        },
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
      sliver: SliverToBoxAdapter(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Responsive column count based on available width —
            // 2 on phones, more automatically on wider screens/tablets.
            final width = constraints.maxWidth;
            int columns = (width / 190).floor().clamp(2, 5);

            const spacing = 10.0;
            final cardWidth =
                (width - spacing * (columns - 1)) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: _vehicles.map((v) {
                return SizedBox(
                  width: cardWidth,
                  child: buildCard(v),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  } 
    }