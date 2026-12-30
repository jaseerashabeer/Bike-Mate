import 'package:flutter/material.dart';
import '../constants.dart';
import '../models/vehicle.dart';

class VehicleDetailScreen extends StatelessWidget {
  final Vehicle vehicle;
  const VehicleDetailScreen({super.key, required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);
    final imageUrl =
        vehicle.galleryImages.isNotEmpty ? vehicle.galleryImages.first : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F0F8),
      appBar: AppBar(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          vehicle.vehicleName,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: imageUrl != null
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(brand),
                      )
                    : _placeholder(brand),
              ),
            ),
            const SizedBox(height: 20),
            // Details card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: brand.withAlpha(18),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VEHICLE DETAILS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _row('REG NO', vehicle.vehicleNumber),
                  _divider(),
                  _row('MODEL YEAR', vehicle.modelYear),
                  _divider(),
                  _row('STATUS', vehicle.status),
                  _divider(),
                  _row('PURCHASE PRICE',
                      '₹${vehicle.purchasePrice.toStringAsFixed(2)}'),
                  _divider(),
                  _row('REPAIR COST',
                      '₹${vehicle.repairCost.toStringAsFixed(2)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: Color(0xFFF0EDF6));

  Widget _placeholder(Color brand) => Container(
        color: brand.withAlpha(15),
        child: Center(
          child: Icon(
            Icons.directions_car_filled_rounded,
            size: 60,
            color: brand.withAlpha(77),
          ),
        ),
      );
}