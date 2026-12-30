class VehicleSale {
  final int id;
  final String saleCode;
  final int? orderId;
  final int vehicleId;

  // vehicle details
  final String vehicleName;
  final String vehicleNumber;
  final String modelYear;
  final String registrationNo;
  final int? owners;
  final double purchasePrice;
  final double repairCost;
  final List<String> galleryImages;

  // buyer details
  final String customerName;
  final String customerPhone;
  final String customerIdentifier;
  final String customerAddress;

  // payment / sale details
  final double sellingPrice;
  final double subtotalAmount;
  final double discountAmount;
  final double gstPercent;
  final double gstAmount;
  final double advanceAmount;
  final double totalAmount;
  final String paymentMethod;
  final String deliveryDate;
  final String createdAt;

  VehicleSale({
    required this.id,
    required this.saleCode,
    this.orderId,
    required this.vehicleId,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.modelYear,
    required this.registrationNo,
    this.owners,
    required this.purchasePrice,
    required this.repairCost,
    required this.galleryImages,
    required this.customerName,
    required this.customerPhone,
    required this.customerIdentifier,
    required this.customerAddress,
    required this.sellingPrice,
    required this.subtotalAmount,
    required this.discountAmount,
    required this.gstPercent,
    required this.gstAmount,
    required this.advanceAmount,
    required this.totalAmount,
    required this.paymentMethod,
    required this.deliveryDate,
    required this.createdAt,
  });

  factory VehicleSale.fromJson(Map<String, dynamic> json) {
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

    return VehicleSale(
      id: toIntOrNull(json['id']) ?? 0,
      saleCode: (json['sale_code'] ?? '-').toString(),
      orderId: toIntOrNull(json['order_id']),
      vehicleId: toIntOrNull(json['vehicle_id']) ?? 0,
      vehicleName: (json['vehicle_name'] ?? 'Vehicle').toString(),
      vehicleNumber: (json['vehicle_number'] ?? '-').toString(),
      modelYear: (json['model_year'] ?? '-').toString(),
      registrationNo: (json['registration_no'] ?? '-').toString(),
      owners: toIntOrNull(json['owners']),
      purchasePrice: toDouble(json['purchase_price']),
      repairCost: toDouble(json['repair_cost']),
      galleryImages: (json['gallery_images'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      customerName: (json['customer_name'] ?? '-').toString(),
      customerPhone: (json['customer_phone'] ?? '-').toString(),
      customerIdentifier: (json['customer_identifier'] ?? '-').toString(),
      customerAddress: (json['customer_address'] ?? '-').toString(),
      sellingPrice: toDouble(json['selling_price']),
      subtotalAmount: toDouble(json['subtotal_amount']),
      discountAmount: toDouble(json['discount_amount']),
      gstPercent: toDouble(json['gst_percent']),
      gstAmount: toDouble(json['gst_amount']),
      advanceAmount: toDouble(json['advance_amount']),
      totalAmount: toDouble(json['total_amount']),
      paymentMethod: (json['payment_method'] ?? '-').toString(),
      deliveryDate: (json['delivery_date'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
