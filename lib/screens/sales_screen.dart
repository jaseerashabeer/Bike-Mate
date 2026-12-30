import 'dart:async';
import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../constants.dart';
import '../models/vehicle_sale.dart';
import 'sale_detail_screen.dart';

class SalesScreen extends StatefulWidget {
  final bool filterTodayOnly; // 👈 Add this line

  const SalesScreen({
    super.key,
    this.filterTodayOnly = false, // 👈 Add this parameter with default false
  });

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final TextEditingController _searchController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _activeQuickRange;
  Timer? _debounce;

  bool _loading = true;
  String? _error;
  List<VehicleSale> _sales = [];

@override
  void initState() {
    super.initState();
    
    // If opened from the green dashboard button, trigger today's filter directly
    if (widget.filterTodayOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _applyQuickRange("today"); 
      });
    } else {
      _load(); // Normal load if opened regularly
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getSales(
      search: _searchController.text.trim(),
      fromDate: _fromDate != null ? _fmtDate(_fromDate!) : "",
      toDate: _toDate != null ? _fmtDate(_toDate!) : "",
    );

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load sales";
        _sales = [];
        _loading = false;
      });
      return;
    }

    final list = (data["sales"] as List? ?? [])
        .map((e) => VehicleSale.fromJson(e as Map<String, dynamic>))
        .toList();

    setState(() {
      _sales = list;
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
      if (isFrom) _fromDate = picked;
      else _toDate = picked;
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
      _searchController.text.isNotEmpty ||
      _fromDate != null ||
      _toDate != null;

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
            if (!widget.filterTodayOnly)
            SliverToBoxAdapter(
              child: _buildFilterBar(brand),
  ),             _buildSliverList(brand),
          ],
        ),
      ),
    );
  }

  // ─── POLISHED SLIVER APP BAR ──────────────────────────────────────────────

  Widget _buildSliverAppBar(Color brand) {
    return SliverAppBar(
      backgroundColor: const Color(0xFF4A148C),
      foregroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      floating: true,
      expandedHeight: 110,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding:
            const EdgeInsetsDirectional.only(start: 20, bottom: 16),
            title: Text(
              widget.filterTodayOnly
              ? "Today's Sales"
              : "Sales History",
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
              right: 20,
              top: 14,
              child: Icon(
                Icons.receipt_long_rounded,
                size: 78,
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
          // ── Header ────────────────────────────────────────────────────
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
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: brand.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${_sales.length} ${_sales.length == 1 ? 'sale' : 'sales'}",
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
                  onTap: () {
                    setState(() {
                      _searchController.clear();
                      _fromDate = null;
                      _toDate = null;
                      _activeQuickRange = null;
                    });
                    _load();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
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

          // ── ONE LINE: Search | From | To ──────────────────────────────
          Row(
            children: [
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: 34,
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: "Search sale...",
                      hintStyle: TextStyle(
                          color: Colors.black.withOpacity(0.35),
                          fontSize: 12),
                      prefixIcon: Icon(Icons.search_rounded,
                          color: brand, size: 16),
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
                        borderSide: BorderSide(
                            color: brand.withOpacity(0.45), width: 1.2),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 72,
                child: _compactDateField(
                  label: "From",
                  value: _fromDate,
                  onTap: () => _pickDate(isFrom: true),
                  brand: brand,
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 72,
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

          // ── Quick chips ───────────────────────────────────────────────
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
          color: hasValue
              ? brand.withOpacity(0.08)
              : const Color(0xFFF4F1F8),
          borderRadius: BorderRadius.circular(10),
          border: hasValue
              ? Border.all(color: brand.withOpacity(0.30), width: 1)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_month_rounded,
                size: 12, color: hasValue ? brand : Colors.black45),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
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
                      size: 42,
                      color: Colors.redAccent.withOpacity(0.8)),
                ),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500),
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

    if (_sales.isEmpty) {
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
                child: Icon(Icons.receipt_long_rounded,
                    size: 48, color: brand.withOpacity(0.55)),
              ),
              const SizedBox(height: 16),
              const Text(
                "No sales found.",
                style: TextStyle(
                    color: Colors.black87,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                "Completed sales will appear here",
                style: TextStyle(
                    color: Colors.black.withOpacity(0.4), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildSaleCard(_sales[index], brand),
          childCount: _sales.length,
        ),
      ),
    );
  }

  // ─── ATTRACTIVE SALE CARD ─────────────────────────────────────────────────

  Widget _buildSaleCard(VehicleSale sale, Color brand) {
    // Use first gallery image if available
    final String? imageUrl =
        sale.galleryImages.isNotEmpty ? sale.galleryImages.first : null;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SaleDetailScreen(saleId: sale.id)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: brand.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Card header strip ──────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    brand.withOpacity(0.09),
                    brand.withOpacity(0.03),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: brand.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.two_wheeler_rounded,
                        size: 14, color: brand),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.vehicleName.toUpperCase(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: brand,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          sale.saleCode,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: brand.withOpacity(0.6),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Sold badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E9E5B).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFF2E9E5B).withOpacity(0.4),
                          width: 1),
                    ),
                    child: const Text(
                      "Sold",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2E9E5B),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Card body ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Vehicle image ──────────────────────────────────
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [
                          brand.withOpacity(0.10),
                          brand.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                          color: brand.withOpacity(0.12), width: 1),
                    ),
                    child: imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _bikePlaceholder(brand),
                            ),
                          )
                        : _bikePlaceholder(brand),
                  ),
                  const SizedBox(width: 12),

                  // ── Vehicle + Buyer info ───────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Vehicle section
                        _sectionLabel(
                            Icons.directions_car_filled_rounded,
                            "Vehicle",
                            brand),
                        const SizedBox(height: 4),
                        _infoRow("Reg No",
                            sale.registrationNo, brand),
                        _infoRow("Year",
                            sale.modelYear, brand),
                        _infoRow("Cost",
                            "₹ ${sale.purchasePrice.toStringAsFixed(0)}", brand),
                        _infoRow("Sold For",
                            "₹ ${sale.sellingPrice.toStringAsFixed(0)}", brand,
                            highlight: true),

                        const SizedBox(height: 8),
                        // Gradient divider
                        Container(
                          height: 1,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                brand.withOpacity(0.15),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Buyer section
                        _sectionLabel(
                            Icons.person_rounded, "Buyer", brand),
                        const SizedBox(height: 4),
                        _infoRow("Name",
                            sale.customerName, brand),
                        _infoRow("Phone",
                            sale.customerPhone, brand),
                        _infoRow("Pay",
                            sale.paymentMethod, brand),
                        _infoRow("Total",
                            "₹ ${sale.totalAmount.toStringAsFixed(0)}", brand,
                            highlight: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Card footer ────────────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFF7F4FB),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  // Delivery date
                  Icon(Icons.local_shipping_rounded,
                      size: 11,
                      color: brand.withOpacity(0.5)),
                  const SizedBox(width: 4),
                  Text(
                    sale.deliveryDate.isNotEmpty
                        ? "Delivery: ${sale.deliveryDate}"
                        : "Tap to view full details",
                    style: TextStyle(
                      fontSize: 11,
                      color: brand.withOpacity(0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 10, color: brand.withOpacity(0.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Bike placeholder ─────────────────────────────────────────────────────

  Widget _bikePlaceholder(Color brand) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.two_wheeler_rounded,
            size: 34, color: brand.withOpacity(0.30)),
        const SizedBox(height: 4),
        Text(
          "No Image",
          style: TextStyle(
            fontSize: 9,
            color: brand.withOpacity(0.4),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ─── Section label ────────────────────────────────────────────────────────

  Widget _sectionLabel(IconData icon, String title, Color brand) {
    return Row(
      children: [
        Icon(icon, size: 11, color: brand),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: brand,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ─── Info row ─────────────────────────────────────────────────────────────

  Widget _infoRow(String label, String value, Color brand,
      {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              "$label:",
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight:
                    highlight ? FontWeight.w800 : FontWeight.w600,
                color: highlight ? brand : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
