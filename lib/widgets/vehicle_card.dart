import 'package:flutter/material.dart';
import '../constants.dart';
import '../models/vehicle.dart';
import '../app_mode.dart';

class VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  final bool isSoldTab;
  final VoidCallback onView;
  final VoidCallback onSell;
  final VoidCallback onAddRepair;
  final VoidCallback onShare;

  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.isSoldTab,
    required this.onView,
    required this.onSell,
    required this.onAddRepair,
    required this.onShare,
  });

  Color _statusColor(String statusValue) {
    switch (statusValue.toLowerCase()) {
      case 'available':
        return const Color(0xFF2E9E5B);
      case 'sold':
        return const Color(AppConstants.brandPurple);
      case 'in_progress':
        return const Color(0xFFE0A429);
      case 'in_repair':
        return const Color(0xFFD9534F);
      default:
        return Colors.black45;
    }
  }

  IconData _statusIcon(String statusValue) {
    switch (statusValue.toLowerCase()) {
      case 'available':
        return Icons.check_circle_rounded;
      case 'sold':
        return Icons.sell_rounded;
      case 'in_progress':
        return Icons.hourglass_bottom_rounded;
      case 'in_repair':
        return Icons.build_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);
    final statusColor = _statusColor(vehicle.statusValue);
    final imageUrl =
        vehicle.galleryImages.isNotEmpty ? vehicle.galleryImages.first : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: brand.withAlpha(22),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── IMAGE ────────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: imageUrl != null
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _imagePlaceholder(brand),
                      )
                    : _imagePlaceholder(brand),
              ),
            ),

            const SizedBox(height: 8),

            // ── NAME + STATUS BADGE ─────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    vehicle.vehicleName,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                      letterSpacing: 0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: statusColor.withAlpha(77),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _statusIcon(vehicle.statusValue),
                    size: 9,
                    color: statusColor,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    vehicle.status,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 7),
            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFF0EDF6),
            ),
            const SizedBox(height: 7),

            // ── DETAIL ROWS ──────────────────────────────────────────
            _detailRow(label: 'REG NO', value: vehicle.vehicleNumber),
            const SizedBox(height: 5),
            _detailRow(label: 'MODEL YEAR', value: vehicle.modelYear),
            const SizedBox(height: 5),
            _detailRow(
              label: 'COST',
              value: '₹${vehicle.purchasePrice.toStringAsFixed(2)}',
            ),
            const SizedBox(height: 5),
            _detailRow(
              label: 'REPAIR',
              value: '₹${vehicle.repairCost.toStringAsFixed(2)}',
            ),

            const SizedBox(height: 8),

            // ── BUTTONS (2x2 grid so labels stay readable) ───────────
            Row(
              children: [
                _miniButton(
                  icon: Icons.visibility_rounded,
                  label: 'View',
                  onTap: onView,
                  brand: brand,
                ),
                const SizedBox(width: 5),
                _miniButton(
                  icon: isSoldTab
                      ? Icons.receipt_rounded
                      : (AppMode.isRental.value ? Icons.key : Icons.sell_rounded),
                  label: isSoldTab
                      ? (AppMode.isRental.value ? 'Rental' : 'Sale')
                      : (AppMode.isRental.value ? 'Rent Out' : 'Sell'),
                  onTap: onSell,
                  brand: brand,
                  isPrimary: !isSoldTab,
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                _miniButton(
                  icon: Icons.build_rounded,
                  label: 'Fix',
                  onTap: onAddRepair,
                  brand: brand,
                ),
                const SizedBox(width: 5),
                _miniButton(
                  icon: Icons.share_rounded,
                  label: 'Share',
                  onTap: onShare,
                  brand: brand,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow({required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bold uppercase label — fixed width so values align
        SizedBox(
          width: 54,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
              letterSpacing: 0.2,
            ),
          ),
        ),
        const Text(
          ': ',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: Colors.black45,
          ),
        ),
        // Normal small value
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w400,
              color: Colors.black54,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _miniButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color brand,
    bool isPrimary = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            gradient: isPrimary
                ? const LinearGradient(
                    colors: [Color(0xFF7B3FE4), Color(0xFF4A1FA8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isPrimary ? null : const Color(0xFFF4F1F8),
            borderRadius: BorderRadius.circular(8),
            border: isPrimary
                ? null
                : Border.all(
                    color: Colors.black.withAlpha(15),
                    width: 1,
                  ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 12,
                color: isPrimary ? Colors.white : brand,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: isPrimary ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder(Color brand) {
    return Container(
      color: brand.withAlpha(15),
      child: Center(
        child: Icon(
          Icons.directions_car_filled_rounded,
          size: 34,
          color: brand.withAlpha(77),
        ),
      ),
    );
  }
}