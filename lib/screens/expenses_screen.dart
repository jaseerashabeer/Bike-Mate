import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../constants.dart';
import '../models/expense.dart';
import 'add_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _searchController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _activeQuickRange;

  Timer? _debounce;

  bool _loading = true;
  String? _error;
  List<Expense> _expenses = [];
  double _totalAmount = 0;

  static const _kinds = ["", "expense", "salary"];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _currentKind => _kinds[_tabController.index];

  String _fmtDate(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final data = await ApiClient.getExpenses(
      kind: _currentKind,
      search: _searchController.text.trim(),
      fromDate: _fromDate != null ? _fmtDate(_fromDate!) : "",
      toDate: _toDate != null ? _fmtDate(_toDate!) : "",
    );

    if (!mounted) return;

    if (data["success"] == false) {
      setState(() {
        _error = data["error"]?.toString() ?? "Failed to load expenses";
        _expenses = [];
        _totalAmount = 0;
        _loading = false;
      });
      return;
    }

    final list = (data["expenses"] as List? ?? [])
        .map((e) => Expense.fromJson(e as Map<String, dynamic>))
        .toList();

    setState(() {
      _expenses = list;
      _totalAmount = (data["total_amount"] as num?)?.toDouble() ?? 0;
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
            SliverToBoxAdapter(child: _buildFilterBar(brand)),
            SliverToBoxAdapter(child: _buildTotalBar(brand)),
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
            MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
          );
          if (added == true) _load();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "Add Expense",
          style: TextStyle(fontWeight: FontWeight.w700),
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
      expandedHeight: 130,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding:
            const EdgeInsetsDirectional.only(start: 20, bottom: 62),
        title: const Text(
          "Expenses",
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
            // Rich gradient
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
            // Glowing orb — top right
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
            // Small orb — bottom left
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
            // Watermark icon
            Positioned(
              right: 20,
              top: 14,
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 78,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
            // Bottom shimmer line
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
      // ── Tab bar ─────────────────────────────────────────────────────────
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(30),
            border:
                Border.all(color: Colors.white.withOpacity(0.18), width: 1),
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
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 13.5),
            unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13.5),
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(height: 40, text: "All"),
              Tab(height: 40, text: "Expenses"),
              Tab(height: 40, text: "Salary"),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FILTER BAR — single line ─────────────────────────────────────────────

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
                    "${_expenses.length} ${_expenses.length == 1 ? 'item' : 'items'}",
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
              // Search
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
                      hintText: "Search expense...",
                      hintStyle: TextStyle(
                          color: Colors.black.withOpacity(0.35),
                          fontSize: 12),
                      prefixIcon: Icon(Icons.search_rounded,
                          color: brand, size: 16),
                      prefixIconConstraints: const BoxConstraints(
                          minWidth: 32, minHeight: 32),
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
                      suffixIconConstraints: const BoxConstraints(
                          minWidth: 28, minHeight: 28),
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
              // From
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
              // To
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
                size: 12,
                color: hasValue ? brand : Colors.black45),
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

  // ─── TOTAL BAR ────────────────────────────────────────────────────────────

  Widget _buildTotalBar(Color brand) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            brand.withOpacity(0.12),
            brand.withOpacity(0.06),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brand.withOpacity(0.15), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: brand.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.account_balance_wallet_rounded,
                size: 14, color: brand),
          ),
          const SizedBox(width: 10),
          const Text(
            "Total",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
          const Spacer(),
          Text(
            "₹${_totalAmount.toStringAsFixed(2)}",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: brand,
            ),
          ),
        ],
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

    if (_expenses.isEmpty) {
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
                  Icons.account_balance_wallet_rounded,
                  size: 48,
                  color: brand.withOpacity(0.55),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "No expenses yet.",
                style: TextStyle(
                    color: Colors.black87,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                "Tap \"Add Expense\" to get started",
                style: TextStyle(
                    color: Colors.black.withOpacity(0.4), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildExpenseCard(_expenses[index], brand),
          childCount: _expenses.length,
        ),
      ),
    );
  }

  // ─── ATTRACTIVE EXPENSE CARD ──────────────────────────────────────────────

  Widget _buildExpenseCard(Expense expense, Color brand) {
    final isSalary = expense.isSalary;

    // Icon and color per type
    final Color typeColor = isSalary
        ? const Color(0xFF1976D2)
        : const Color(0xFFE65100);
    final IconData typeIcon = isSalary
        ? Icons.badge_rounded
        : Icons.receipt_long_rounded;
    final String typeLabel = isSalary ? "Salary" : "Expense";

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: brand.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Left color accent bar ────────────────────────────────────
          Container(
            width: 4,
            height: 72,
            decoration: BoxDecoration(
              color: typeColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
            ),
          ),

          // ── Icon ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(typeIcon, size: 20, color: typeColor),
            ),
          ),

          // ── Content ───────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          expense.expenseName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        expense.expenseNo,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black.withOpacity(0.4),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatDateTime(expense.createdAt),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.black.withOpacity(0.4),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Show staff info if salary
                  if (isSalary && expense.staffNo != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.person_outline_rounded,
                            size: 11,
                            color: typeColor.withOpacity(0.7)),
                        const SizedBox(width: 3),
                        Text(
                          "Staff: ${expense.staffNo}",
                          style: TextStyle(
                            fontSize: 11,
                            color: typeColor.withOpacity(0.8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Amount + badge ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${expense.amount.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: typeColor,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: typeColor.withOpacity(0.30), width: 1),
                  ),
                  child: Text(
                    typeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: typeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Format datetime ──────────────────────────────────────────────────────

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return "-";
    try {
      final dt = DateTime.parse(raw);
      return "${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return raw;
    }
  }
}