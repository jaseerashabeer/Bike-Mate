import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_drawer.dart';
import '../../api/api_client.dart';
import '../../auth_storage.dart';
import '../../app_mode.dart';
import '../../route_observer.dart';
import '../../models/vehicle.dart';
import '../../models/vehicle_sale.dart';
import 'login_screen.dart';
import '../screens/inventory_screen.dart';
import '../screens/sales_screen.dart';
import '../screens/rentals_screen.dart';
import '../screens/expenses_screen.dart';
import '../screens/add_vehicle_screen.dart';
import '../screens/add_expense_screen.dart';
import '../screens/vehicle_detail_screen.dart';
import '../screens/sale_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with RouteAware {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  bool isMenuOpen = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _searchLayerLink = LayerLink();
  OverlayEntry? _searchOverlay;
  Timer? _searchDebounce;
  bool _searchLoading = false;
  List<Vehicle> _suggestedVehicles = [];
  List<VehicleSale> _suggestedSales = [];
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _activeQuickRange;

  @override
  void initState() {
    super.initState();
    _load();
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        _removeSearchOverlay();
      } else if (_searchController.text.trim().isNotEmpty) {
        _showSearchOverlay();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _removeSearchOverlay();
    _searchController.dispose();
    _searchFocusNode.dispose();
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
  }

  /// Called when a screen pushed on top of the dashboard (e.g. Inventory,
  /// Sell/Rent Out, Rentals) is popped and the dashboard becomes visible
  /// again — refresh so numbers (Total Rentals, Rental Revenue, etc.)
  /// reflect whatever just happened, instead of showing stale data from
  /// when the dashboard first loaded.
  @override
  void didPopNext() {
    _load();
  }

  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _fmtDateDisplay(DateTime d) =>
      "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}";

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // Keep AppMode in sync in case an admin toggled Sale/Rental mode
    // from another device/session.
    unawaited(ApiClient.getProfile());

    final data = await ApiClient.getDashboard(
      fromDate: _fromDate != null ? _fmtDate(_fromDate!) : "",
      toDate: _toDate != null ? _fmtDate(_toDate!) : "",
    );

    if (!mounted) return;

    if (data.containsKey('error')) {
      setState(() {
        _error = data['error'];
        _loading = false;
      });
    } else {
      setState(() {
        _data = data;
        _loading = false;
      });
    }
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

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? DateTime.now(),
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF1A237E),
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
        // A "From" date with no "To" wouldn't actually narrow anything
        // on the backend, so default "To" to today.
        _toDate ??= DateTime.now();
      } else {
        _toDate = picked;
        // A "To" date with no "From" wouldn't actually narrow anything
        // on the backend, so default "From" to the start of that year.
        _fromDate ??= DateTime(picked.year, 1, 1);
      }
      // Guard against an inverted range (From picked after To, or vice versa).
      if (_fromDate != null &&
          _toDate != null &&
          _fromDate!.isAfter(_toDate!)) {
        final swap = _fromDate;
        _fromDate = _toDate;
        _toDate = swap;
      }
    });
    _load();
  }

  bool get _hasActiveFilters => _fromDate != null || _toDate != null;

  void _clearFilters() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _activeQuickRange = null;
    });
    _load();
  }

  void _runSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InventoryScreen(initialSearch: q),
      ),
    );
  }

  // ── LIVE SEARCH SUGGESTIONS (Flipkart-style dropdown) ──
  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _suggestedVehicles = [];
        _suggestedSales = [];
        _searchLoading = false;
      });
      _removeSearchOverlay();
      return;
    }
    setState(() => _searchLoading = true);
    _showSearchOverlay();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _fetchSuggestions(q);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    final results = await Future.wait([
      ApiClient.getInventory(tab: "vehicles", search: query),
      ApiClient.getSales(search: query),
    ]);
    if (!mounted) return;

    final inventoryData = results[0];
    final salesData = results[1];

    final vehicles = (inventoryData["vehicles"] as List? ?? [])
        .map((e) => Vehicle.fromJson(e as Map<String, dynamic>))
        .take(5)
        .toList();

    final sales = (salesData["sales"] as List? ?? [])
        .map((e) => VehicleSale.fromJson(e as Map<String, dynamic>))
        .take(5)
        .toList();

    setState(() {
      _suggestedVehicles = vehicles;
      _suggestedSales = sales;
      _searchLoading = false;
    });
    _showSearchOverlay();
  }

  void _showSearchOverlay() {
    _removeSearchOverlay();
    if (!_searchFocusNode.hasFocus) return;
    final overlay = Overlay.of(context);
    _searchOverlay = OverlayEntry(
      builder: (context) => Positioned(
        width: MediaQuery.of(context).size.width - 40,
        child: CompositedTransformFollower(
          link: _searchLayerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 44),
          child: _buildSuggestionsDropdown(),
        ),
      ),
    );
    overlay.insert(_searchOverlay!);
  }

  void _removeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  void _selectVehicleSuggestion(Vehicle vehicle) {
    _searchController.text = vehicle.vehicleName;
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VehicleDetailScreen(vehicle: vehicle),
      ),
    );
  }

  void _selectSaleSuggestion(VehicleSale sale) {
    _searchController.text = sale.customerName;
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SaleDetailScreen(saleId: sale.id),
      ),
    );
  }

  Widget _buildSuggestionsDropdown() {
    const brand = Color(0xFF1A237E);
    final hasResults =
        _suggestedVehicles.isNotEmpty || _suggestedSales.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 340),
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(46),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: _searchLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                ),
              )
            : !hasResults
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                    child: Text(
                      "No matching vehicles, owners, or customers found",
                      style: TextStyle(color: Colors.black54, fontSize: 12.5),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    children: [
                      if (_suggestedVehicles.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(14, 6, 14, 4),
                          child: Text(
                            "VEHICLES",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.black38,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        ..._suggestedVehicles.map(
                          (v) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.two_wheeler_rounded,
                                color: brand, size: 20),
                            title: Text(
                              v.vehicleName,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              "${v.vehicleNumber} • ${v.status}",
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onTap: () => _selectVehicleSuggestion(v),
                          ),
                        ),
                      ],
                      if (_suggestedSales.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(14, 6, 14, 4),
                          child: Text(
                            "CUSTOMERS / SALES",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.black38,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        ..._suggestedSales.map(
                          (s) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.person_rounded,
                                color: brand, size: 20),
                            title: Text(
                              s.customerName,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              "${s.vehicleName} • ${s.vehicleNumber}",
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onTap: () => _selectSaleSuggestion(s),
                          ),
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }

    bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600 &&
      MediaQuery.of(context).size.width < 1000;

  bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1000;

  double _headerHeight(BuildContext context) {
    if (isDesktop(context)) return 176;
    if (isTablet(context)) return 168;
    return 190;
  }

  Future<void> _showLogoutDialog() async {
    final bool? confirmLogout = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, color: AppColors.danger),
              SizedBox(width: 10),
              Text("Logout", style: AppTextStyles.title),
            ],
          ),
          content: const Text(
            "Do you really want to logout from Bike Mate?",
            style: AppTextStyles.body,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("No"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                "Yes",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmLogout == true) {
      _logout();
    }
  }

  Future<void> _logout() async {
    await AuthStorage.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(_headerHeight(context)),
        child: Container(
          height: _headerHeight(context),
          decoration: const BoxDecoration(
            // ── Polished multi-stop premium gradient ──
            gradient: LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF283593), Color(0xFF1A237E)],
              stops: [0.0, 0.5, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(26),
              bottomRight: Radius.circular(26),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x663949AB),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(26),
              bottomRight: Radius.circular(26),
            ),
            child: Stack(
            children: [
              // ── Subtle gloss overlay arc at top-center ──
              Positioned(
                top: -30,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 320,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(160),
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withAlpha(20),
                          Colors.transparent,
                        ],
                        radius: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
              // ── Bottom shimmer border ──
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
                        const Color(0xFF7986CB).withAlpha(179),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                    children: [
                      // ── App title with subtle text shadow ──
                      Text(
                        "BIKE MATE",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isDesktop(context)? 30: isTablet(context)? 24: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          shadows: const [
                            Shadow(
                              color: Color(0x553949AB),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      const Spacer(),
                      // ── Styled Refresh Button ──
                      // 
                      GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Settings coming soon"),
                              duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(31),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withAlpha(64),
                                  width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withAlpha(20),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                 child: Icon(
                                  Icons.settings_rounded,
                                  color: Colors.white,
                                  size: isDesktop(context)? 28: isTablet(context)? 24: 20,
                                    ),
                                  ),
                                ),
                      const SizedBox(width: 10),
                      // ── Styled Logout Button (danger tint) ──
                      GestureDetector(
                        onTap: _showLogoutDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF5252).withAlpha(46),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFFF5252).withAlpha(102),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF5252).withAlpha(38),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        child: Icon(
                          Icons.logout_rounded,
                          color: const Color(0xFFFF7070),
                          size: isDesktop(context)? 28: isTablet(context)? 24: 20,
                          ),
                        ),
                      ),
                    ],
                      ),
                      const SizedBox(height: 14),
                      // ── Search + date filter row (glass style, lives in the app bar) ──
                      Row(
                        children: [
                          Expanded(
                            flex: isMobile(context) ? 3 : 5,
                            child: _headerSearchField(),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: isMobile(context) ? 60 : 72,
                            child: _headerDateChip(
                              label: "From",
                              value: _fromDate,
                              onTap: () => _pickDate(isFrom: true),
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: isMobile(context) ? 60 : 72,
                            child: _headerDateChip(
                              label: "To",
                              value: _toDate,
                              onTap: () => _pickDate(isFrom: false),
                            ),
                          ),
                          if (_hasActiveFilters) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _clearFilters,
                              child: Container(
                                height: 36,
                                width: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(31),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(64),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(Icons.close_rounded,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      // ── Quick range chips row ──
                      Row(
                        children: [
                          _headerQuickChip("Today", "today"),
                          const SizedBox(width: 6),
                          _headerQuickChip("Week", "week"),
                          const SizedBox(width: 6),
                          _headerQuickChip("Month", "month"),
                          const SizedBox(width: 6),
                          _headerQuickChip("Year", "year"),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _buildError()
            : RefreshIndicator(
                onRefresh: _load,
                child: _buildBody(),
              ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            _error ?? 'Failed to load dashboard',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A237E),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: isDesktop(context)? 18: isTablet(context)? 14: 10,vertical: isDesktop(context)? 14: isTablet(context)? 10: 8,),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final metrics = (_data?['metrics'] as Map<String, dynamic>?) ?? {};
    final recentVehicles = (_data?['recent_vehicles'] as List?) ?? [];
    final recentSales = (_data?['recent_sales'] as List?) ?? [];
    final recentExpenses = (_data?['recent_expenses'] as List?) ?? [];

    final mobile = isMobile(context);
    final tablet = isTablet(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(mobile ? 10 : 18, 16,mobile ? 10 : 18, 24,),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMetricGrid(metrics),
                const SizedBox(height: 20),
                if (mobile)
                  Column(
                    children: [
                      _buildVehicleStatusChart(metrics),
                      const SizedBox(height: 16),
                      _buildSalesTrendChart(recentSales),
                      const SizedBox(height: 16),
                      _buildExpensesBarChart(recentExpenses),
                    ],
                  )
                else if (tablet)
                  Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildVehicleStatusChart(metrics)),
                          const SizedBox(width: 14),
                          Expanded(child: _buildSalesTrendChart(recentSales)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildExpensesBarChart(recentExpenses),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildVehicleStatusChart(metrics)),
                      const SizedBox(width: 14),
                      Expanded(child: _buildSalesTrendChart(recentSales)),
                      const SizedBox(width: 14),
                      Expanded(child: _buildExpensesBarChart(recentExpenses)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── SEARCH + DATE FILTER (frosted glass, lives inside the app bar) ──
  Widget _headerSearchField() {
    const brand = Color(0xFF1A237E);
    return CompositedTransformTarget(
      link: _searchLayerLink,
      child: SizedBox(
        height: 36,
        child: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: _onSearchChanged,
          onSubmitted: _runSearch,
          textInputAction: TextInputAction.search,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: brand,
          ),
          cursorColor: brand,
          decoration: InputDecoration(
            hintText: "Search vehicle, reg no, owner, customer...",
            hintStyle: const TextStyle(
              color: Colors.black38,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: const Icon(Icons.search_rounded,
                color: brand, size: 18),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 34, minHeight: 34),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _onSearchChanged("");
                  },
                  child: const Icon(Icons.close_rounded,
                      color: Colors.black45, size: 18),
                );
              },
            ),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 34, minHeight: 28),
            filled: true,
            fillColor: Colors.white.withAlpha(214),
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withAlpha(90)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withAlpha(90)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: brand, width: 1.4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerDateChip({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: hasValue ? Colors.white.withAlpha(56) : Colors.white.withAlpha(31),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withAlpha(hasValue ? 110 : 51),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_month_rounded,
              size: 12,
              color: Colors.white.withAlpha(hasValue ? 255 : 179),
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                hasValue ? _fmtDateDisplay(value) : label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withAlpha(hasValue ? 255 : 179),
                  fontWeight: hasValue ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerQuickChip(String label, String key) {
    final active = _activeQuickRange == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => _applyQuickRange(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.white.withAlpha(31),
            borderRadius: BorderRadius.circular(8),
            border: active
                ? null
                : Border.all(color: Colors.white.withAlpha(51)),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(46),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: active ? const Color(0xFF1A237E) : Colors.white,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                fontSize: 11.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sidebarItem({
    required IconData icon,
    required String label,
    required List<Color> colors,
    required String badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: colors[1].withAlpha(102),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(64),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: Colors.white, size: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(64),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                height: 1.3,
                shadows: [
                  Shadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 1)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(64),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarShortcut({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool accentBorder = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: accentBorder
                ? const Color(0xFF5C6BC0).withAlpha(77)
                : Colors.white.withAlpha(38),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricGrid(Map<String, dynamic> m) {
    final soldCount = _intVal(m['sold']);
    final totalProfit = _dblVal(m['profit']);
    final avgProfitPerVehicle = soldCount > 0 ? totalProfit / soldCount : 0.0;
    final isRental = AppMode.isRental.value;
    final totalRevenue = _dblVal(m['total_revenue']);
    final activeRentals = _intVal(m['active_rentals']);

    final cards = [
      _MetricDef(
        label: 'Total Vehicles',
        value: _intVal(m['total_vehicles']),
        isCurrency: false,
        colors: [const Color(0xFF4158D0), const Color(0xFFC850C0)],
        icon: Icons.directions_bike_rounded,
      ),
      _MetricDef(
        label: isRental ? 'Total Rentals' : 'Total Sales',
        value: _dblVal(m['total_sales']),
        isCurrency: false,
        colors: [const Color(0xFF0093E9), const Color(0xFF80D0C7)],
        icon: Icons.receipt_long_rounded,
      ),
      _MetricDef(
        label: 'Purchase',
        value: _dblVal(m['purchase']),
        isCurrency: true,
        colors: [const Color(0xFF00B09B), const Color(0xFF96C93D)],
        icon: Icons.shopping_cart_rounded,
      ),
      _MetricDef(
        label: 'Expenses',
        value: _dblVal(m['expenses']),
        isCurrency: true,
        colors: [const Color(0xFFFF416C), const Color(0xFFFF4B2B)],
        icon: Icons.account_balance_wallet_rounded,
      ),
      _MetricDef(
        label: 'Available',
        value: _intVal(m['available']),
        isCurrency: false,
        colors: [const Color(0xFF4FACFE), const Color(0xFF00F2FE)],
        icon: Icons.check_circle_outline_rounded,
      ),
      _MetricDef(
        label: isRental ? 'Today Rentals' : 'Today Sales',
        value: _intVal(m['today_sales']),
        isCurrency: false,
        colors: [const Color(0xFF43E97B), const Color(0xFF38F9D7)],
        icon: Icons.today_rounded,
      ),
      _MetricDef(
        label: 'Under Repair',
        value: _intVal(m['under_repair']),
        isCurrency: false,
        colors: [const Color(0xFFFA709A), const Color(0xFFFEE140)],
        icon: Icons.build_circle_outlined,
      ),
      // 'Ready to Sale' and 'Sold Vehicles' are intentionally left out here —
      // that data is already surfaced by the 'Available' card above and the
      // vehicle status donut chart below, so repeating it as separate tiles
      // was redundant.
      if (isRental)
        _MetricDef(
          label: 'Rental Revenue',
          value: totalRevenue,
          isCurrency: true,
          colors: [const Color(0xFF667EEA), const Color(0xFF764BA2)],
          icon: Icons.trending_up_rounded,
        )
      else
        _MetricDef(
          label: 'Total Profit',
          value: totalProfit,
          isCurrency: true,
          colors: [const Color(0xFF667EEA), const Color(0xFF764BA2)],
          icon: Icons.trending_up_rounded,
        ),
      // 'Repair Cost' — total spent repairing vehicles. Distinct from
      // 'Purchase' (acquisition cost) and 'Expenses' (general business
      // costs), so it isn't shown anywhere else on the dashboard.
      // Expects a `repair_cost` field from the metrics API (same naming
      // pattern as purchase/expenses/profit); shows ₹0 until that's added.
      _MetricDef(
        label: 'Repair Cost',
        value: _dblVal(m['repair_cost']),
        isCurrency: true,
        colors: [const Color(0xFFF857A6), const Color(0xFFFF5858)],
        icon: Icons.handyman_rounded,
      ),
      // 'Avg. Profit / Vehicle' — total profit divided by vehicles sold.
      // Computed entirely client-side from data already fetched, so it
      // needs no backend changes and can't drift out of sync.
      if (isRental)
        _MetricDef(
          label: 'Active Rentals',
          value: activeRentals,
          isCurrency: false,
          colors: [const Color(0xFF11998E), const Color(0xFF38EF7D)],
          icon: Icons.pending_actions_rounded,
        )
      else
        _MetricDef(
          label: 'Avg. Profit / Vehicle',
          value: avgProfitPerVehicle,
          isCurrency: true,
          colors: [const Color(0xFF11998E), const Color(0xFF38EF7D)],
          icon: Icons.insights_rounded,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width < 420
            ? 2
            : width < 700
                ? 3
                : width < 1000
                    ? 4
                    : 5;
        final childAspectRatio = width < 360
            ? 1.3
            : width < 420
                ? 1.45
                : width < 700
                    ? 1.7
                    : width < 1000
                        ? 1.9
                        : 2.2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: cards.length,
          itemBuilder: (_, i) {
            final def = cards[i];
            VoidCallback? tap;
            switch (def.label) {
              case 'Total Vehicles':
              case 'Purchase':
              case 'Available':
              case 'Repair Cost':
                tap = () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const InventoryScreen()),
                    );
                break;
              case 'Expenses':
                tap = () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                    );
                break;
              case 'Total Sales':
              case 'Total Rentals':
              case 'Total Profit':
              case 'Rental Revenue':
              case 'Active Rentals':
                tap = () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppMode.isRental.value
                            ? const RentalsScreen()
                            : const SalesScreen(),
                      ),
                    );
                break;
              default:
                tap = null;
            }
            return _MetricCard(def: def, onTap: tap);
          },
        );
      },
    );
  }

  // ── CHART 1: Vehicle Status Donut ──
  Widget _buildVehicleStatusChart(Map<String, dynamic> metrics) {
    final isRental = AppMode.isRental.value;
    final available = _intVal(metrics['available']);
    final repair = _intVal(metrics['under_repair']);
    // Current vehicle status counts (mutually exclusive with available/repair),
    // not the all-time transaction count used by the Total Sales/Rentals card.
    final sold = isRental
        ? _intVal(metrics['rented_count'])
        : _intVal(metrics['sold_count']);
    final soldLabel = isRental ? 'Rented' : 'Sold';
    final sections = <PieChartSectionData>[];

    if (available > 0) {
      sections.add(PieChartSectionData(
        value: available,
        color: const Color(0xFF4FACFE),
        title: '${available.toInt()}',
        radius: 35,
        titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white),
      ));
    }
    if (repair > 0) {
      sections.add(PieChartSectionData(
        value: repair,
        color: const Color(0xFFFFA726),
        title: '${repair.toInt()}',
        radius: 35,
        titleStyle: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: Colors.white),
      ));
    }
    if (sold > 0) {
      sections.add(PieChartSectionData(
        value: sold,
        color: const Color(0xFFEF5350),
        title: '${sold.toInt()}',
        radius: 35,
        titleStyle: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: Colors.white),
      ));
    }
    if (sections.isEmpty) {
      sections.add(PieChartSectionData(value: 1, color: Colors.grey.shade300, title: '', radius: 25));
    }

    return _ChartCard(
      title: 'Vehicle Status',
      icon: Icons.pie_chart_rounded,
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(PieChartData(sectionsSpace: 3, centerSpaceRadius: 20, sections: sections)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _legendDot(const Color(0xFF4FACFE), 'Available (${available.toInt()})'),
              _legendDot(const Color(0xFFFFA726), 'Repair (${repair.toInt()})'),
              _legendDot(const Color(0xFFEF5350), '$soldLabel (${sold.toInt()})'),
            ],
          ),
        ],
      ),
    );
  }

  // ── CHART 2: Sales Trend Line ──
  Widget _buildSalesTrendChart(List recentSales) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final Map<String, double> countByDay = {
      for (final d in days) '${d.month}/${d.day}': 0,
    };
    for (final sale in recentSales) {
      final raw = sale['sale_date']?.toString() ??
          sale['created_at']?.toString() ??
          sale['date']?.toString() ??
          '';
      if (raw.length >= 10) {
        try {
          final d = DateTime.parse(raw.substring(0, 10));
          final key = '${d.month}/${d.day}';
          if (countByDay.containsKey(key)) {
            countByDay[key] = (countByDay[key] ?? 0) + 1;
          }
        } catch (_) {}
      }
    }
    final labels = countByDay.keys.toList();
    final spots = List.generate(labels.length, (i) => FlSpot(i.toDouble(), countByDay[labels[i]]!));
    final maxY = countByDay.values.fold(0.0, (a, b) => a > b ? a : b);

    return _ChartCard(
      title: 'Sales Trend (7 Days)',
      icon: Icons.show_chart_rounded,
      child: SizedBox(
        height: 220,
        child: LineChart(
          LineChartData(
            minY: 0,
            maxY: maxY < 1 ? 3 : maxY + 1,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFEDE7F6), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (v, _) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: 1,
                  getTitlesWidget: (v, _) {
                    final idx = v.toInt();
                    if (idx < 0 || idx >= labels.length) return const SizedBox();
                    return Text(labels[idx], style: const TextStyle(fontSize: 9, color: Colors.grey));
                  },
                ),
              ),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            lineBarsData: [LineBarsData(spots, now)],
          ),
        ),
      ),
    );
  }

  LineChartBarData LineBarsData(List<FlSpot> spots, DateTime now) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: const Color(0xFF0093E9),
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0093E9).withAlpha(64),
            const Color(0xFF0093E9).withAlpha(0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  // ── CHART 3: Recent Expenses Bar ──
  Widget _buildExpensesBarChart(List recentExpenses) {
    final items = recentExpenses.take(5).toList();
    if (items.isEmpty) {
      return _ChartCard(
        title: 'Recent Expenses',
        icon: Icons.bar_chart_rounded,
        child: const SizedBox(
          height: 220,
          child: Center(child: Text('No expenses yet', style: TextStyle(color: Colors.grey))),
        ),
      );
    }

    final maxY = items.fold(0.0, (max, e) {
      final v = double.tryParse(e['amount']?.toString() ?? '0') ?? 0;
      return v > max ? v : max;
    });

    final safeMaxY = maxY <= 0 ? 100.0 : maxY * 1.25;
    final interval = safeMaxY / 4;

    final barGroups = List.generate(items.length, (i) {
      final amount = double.tryParse(items[i]['amount']?.toString() ?? '0') ?? 0;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: amount,
            color: const Color(0xFFFF416C),
            width: 18,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      );
    });

    final labels = items.map((e) {
      final name = e['category']?.toString() ?? e['title']?.toString() ?? e['name']?.toString() ?? '?';
      return name.length > 6 ? name.substring(0, 6) : name;
    }).toList();

    return _ChartCard(
      title: 'Recent Expenses',
      icon: Icons.bar_chart_rounded,
      child: SizedBox(
        height: 220,
        child: BarChart(
          BarChartData(
            maxY: safeMaxY,
            barGroups: barGroups,
            gridData: const FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: defaultGridLine,
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  interval: interval,
                  getTitlesWidget: (v, _) => Text(_fmtNum(v), style: const TextStyle(fontSize: 9, color: Colors.grey)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: 1,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();
                    return Text(labels[i], style: const TextStyle(fontSize: 9, color: Colors.grey));
                  },
                ),
              ),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
          ),
        ),
      ),
    );
  }

  static FlLine defaultGridLine(_) => const FlLine(color: Color(0xFFEDE7F6), strokeWidth: 1);

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black87)),
      ],
    );
  }

  static double _dblVal(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0.0;
  static double _intVal(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0.0;
}

// ─────────────────────────────────────────────────────────────────────────
// METRIC DEF
// ─────────────────────────────────────────────────────────────────────────
class _MetricDef {
  final String label;
  final double value;
  final bool isCurrency;
  final List<Color> colors;
  final IconData icon;
  const _MetricDef({
    required this.label,
    required this.value,
    required this.isCurrency,
    required this.colors,
    required this.icon,
  });
}

// ─────────────────────────────────────────────────────────────────────────
// METRIC CARD
// ─────────────────────────────────────────────────────  ────────────────────
class _MetricCard extends StatelessWidget {
  final _MetricDef def;
  final VoidCallback? onTap;
  const _MetricCard({required this.def, this.onTap});

  String get _displayValue {
    if (!def.isCurrency) return def.value.toInt().toString();
    final v = def.value;
    final prefix = v < 0 ? '-₹' : '₹';
    final abs = v.abs();
    if (abs >= 10000000) return '$prefix${(abs / 10000000).toStringAsFixed(1)}Cr';
    if (abs >= 100000) return '$prefix${(abs / 100000).toStringAsFixed(1)}L';
    return '$prefix${_indianComma(abs)}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: def.colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: def.colors[1].withAlpha(115),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                right: -18, top: -18,
                child: Container(
                  width: 85, height: 85,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(33)),
                ),
              ),
              Positioned(
                right: -6, bottom: -22,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(20)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(color: Colors.white.withAlpha(71), borderRadius: BorderRadius.circular(10)),
                          child: Icon(def.icon, color: Colors.white, size: 17),
                        ),
                        if (onTap != null)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(color: Colors.white.withAlpha(51), borderRadius: BorderRadius.circular(6)),
                            child: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 9),
                          ),
                      ],
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _displayValue,
                            style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white,
                              height: 1.1, letterSpacing: -0.5,
                              shadows: [Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2))],
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            def.label.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFFFFFFFF), letterSpacing: 1.2,
                              shadows: [
                                Shadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 2)),
                                Shadow(color: Color(0x55000000), blurRadius: 3, offset: Offset(0, 1)),
                              ],
                            ),
                            maxLines: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// CHART CARD CONTAINER
// ─────────────────────────────────────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _ChartCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200, width: 1)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: const Color(0xFF1A237E)),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1A237E))),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(14), child: child),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────────────────

/// Indian-style thousands grouping (e.g. 2500 -> "2,500", 1234567 -> handled
/// by the Cr/L abbreviation above this range instead). Used so amounts under
/// ₹1,00,000 show their exact value instead of a lossy "K" rounding — the
/// difference between ₹2,500 and "₹3K" matters at that scale.
String _indianComma(num value) {
  final n = value.round();
  final s = n.abs().toString();
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

String _fmtNum(dynamic v) {
  final d = double.tryParse(v?.toString() ?? '0') ?? 0.0;
  final prefix = d < 0 ? '-' : '';
  final abs = d.abs();
  if (abs >= 10000000) return '$prefix${(abs / 10000000).toStringAsFixed(1)}Cr';
  if (abs >= 100000) return '$prefix${(abs / 100000).toStringAsFixed(1)}L';
  return '$prefix${_indianComma(abs)}';
}