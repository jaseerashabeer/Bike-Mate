import 'package:flutter/material.dart';

import '../models/vehicle_sale.dart';

class SaleCard extends StatelessWidget {
  final VehicleSale sale;
  final VoidCallback? onTap;

  const SaleCard({
    super.key,
    required this.sale,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final image = sale.galleryImages.isNotEmpty ? sale.galleryImages.first : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E2F2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        sale.vehicleName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F1233),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCEBFF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        "Sold",
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F1233),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // left: bike image, right: two columns (vehicle + buyer)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 96,
                        height: 130,
                        color: const Color(0xFFFAF9FC),
                        child: image == null
                            ? const Center(
                                child: Text(
                                  "BIKE\nIMG",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              )
                            : Image.network(
                                image,
                                fit: BoxFit.cover,
                                width: 96,
                                height: 130,
                                loadingBuilder: (ctx, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                  );
                                },
                                errorBuilder: (ctx, err, st) => const Center(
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
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // vehicle details column
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _colHeader("Vehicle"),
                                const SizedBox(height: 4),
                                _kv("Reg No", sale.vehicleNumber),
                                _kv("Model", sale.modelYear),
                                _kv("Cost",
                                    "\u20B9 ${sale.purchasePrice.toStringAsFixed(0)}"),
                                _kv("Sold",
                                    "\u20B9 ${sale.sellingPrice.toStringAsFixed(0)}"),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // buyer details column
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _colHeader("Buyer"),
                                const SizedBox(height: 4),
                                _kv("Name", sale.customerName),
                                _kv("Phone", sale.customerPhone),
                                _kv("Pay", sale.paymentMethod),
                                _kv("Total",
                                    "\u20B9 ${sale.totalAmount.toStringAsFixed(0)}"),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _colHeader(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: Color(0xFF7A5FA6),
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _kv(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF1F1233)),
          children: [
            TextSpan(
              text: "$key: ",
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}