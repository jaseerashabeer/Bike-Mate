class Vehicle {
  final int id;
  final String vehicleName;
  final String vehicleNumber;
  final String modelYear;
  final double purchasePrice;
  final double repairCost;
  final String status; // display label e.g. "Available", "Sold"
  final String statusValue; // normalized e.g. "available", "sold", "in_repair"
  final List<String> galleryImages;
  final int? saleOrderId;
  final int? saleId;

  Vehicle({
    required this.id,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.modelYear,
    required this.purchasePrice,
    required this.repairCost,
    required this.status,
    required this.statusValue,
    required this.galleryImages,
    this.saleOrderId,
    this.saleId,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    int? toIntOrNull(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      return int.tryParse(v.toString());
    }

    return Vehicle(
      id: toIntOrNull(json['id']) ?? 0,
      vehicleName: (json['vehicle_name'] ?? 'Vehicle').toString(),
      vehicleNumber: (json['vehicle_number'] ?? '-').toString(),
      modelYear: (json['model_year'] ?? '-').toString(),
      purchasePrice: toDouble(json['purchase_price']),
      repairCost: toDouble(json['repair_cost']),
      status: (json['status'] ?? 'Available').toString(),
      statusValue: (json['status_value'] ?? 'available').toString(),
      galleryImages: (json['gallery_images'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      saleOrderId: toIntOrNull(json['sale_order_id']),
      saleId: toIntOrNull(json['sale_id']),
    );
  }
}