class VehicleRental {
  final int id;
  final String rentalCode;
  final int? orderId;
  final int vehicleId;

  // vehicle details
  final String vehicleName;
  final String vehicleNumber;
  final String modelYear;
  final String registrationNo;
  final int? owners;
  final List<String> galleryImages;

  // renter details
  final String customerName;
  final String customerPhone;
  final String customerIdentifier;
  final String customerAddress;

  // rental terms
  final String rateType; // hourly | daily | weekly
  final double rateAmount;
  final double durationUnits;
  final String rentalStartDate;
  final String rentalEndDate;
  final String actualReturnDate;

  // money
  final double rentalAmount;
  final double securityDeposit;
  final double depositRefunded;
  final double lateFee;
  final double extraCharges;
  final double discountAmount;
  final double gstPercent;
  final double gstAmount;
  final double advanceAmount;
  final double totalAmount;
  final String paymentMethod;

  final String status; // Active | Returned
  final bool isOverdue;
  final String createdAt;

  VehicleRental({
    required this.id,
    required this.rentalCode,
    this.orderId,
    required this.vehicleId,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.modelYear,
    required this.registrationNo,
    this.owners,
    required this.galleryImages,
    required this.customerName,
    required this.customerPhone,
    required this.customerIdentifier,
    required this.customerAddress,
    required this.rateType,
    required this.rateAmount,
    required this.durationUnits,
    required this.rentalStartDate,
    required this.rentalEndDate,
    required this.actualReturnDate,
    required this.rentalAmount,
    required this.securityDeposit,
    required this.depositRefunded,
    required this.lateFee,
    required this.extraCharges,
    required this.discountAmount,
    required this.gstPercent,
    required this.gstAmount,
    required this.advanceAmount,
    required this.totalAmount,
    required this.paymentMethod,
    required this.status,
    required this.isOverdue,
    required this.createdAt,
  });

  bool get isActive => status.toLowerCase() == "active";

  factory VehicleRental.fromJson(Map<String, dynamic> json) {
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

    return VehicleRental(
      id: toIntOrNull(json['id']) ?? 0,
      rentalCode: (json['rental_code'] ?? '-').toString(),
      orderId: toIntOrNull(json['order_id']),
      vehicleId: toIntOrNull(json['vehicle_id']) ?? 0,
      vehicleName: (json['vehicle_name'] ?? 'Vehicle').toString(),
      vehicleNumber: (json['vehicle_number'] ?? '-').toString(),
      modelYear: (json['model_year'] ?? '-').toString(),
      registrationNo: (json['registration_no'] ?? '-').toString(),
      owners: toIntOrNull(json['owners']),
      galleryImages: (json['gallery_images'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      customerName: (json['customer_name'] ?? '-').toString(),
      customerPhone: (json['customer_phone'] ?? '-').toString(),
      customerIdentifier: (json['customer_identifier'] ?? '-').toString(),
      customerAddress: (json['customer_address'] ?? '-').toString(),
      rateType: (json['rate_type'] ?? 'daily').toString(),
      rateAmount: toDouble(json['rate_amount']),
      durationUnits: toDouble(json['duration_units']),
      rentalStartDate: (json['rental_start_date'] ?? '').toString(),
      rentalEndDate: (json['rental_end_date'] ?? '').toString(),
      actualReturnDate: (json['actual_return_date'] ?? '').toString(),
      rentalAmount: toDouble(json['rental_amount']),
      securityDeposit: toDouble(json['security_deposit']),
      depositRefunded: toDouble(json['deposit_refunded']),
      lateFee: toDouble(json['late_fee']),
      extraCharges: toDouble(json['extra_charges']),
      discountAmount: toDouble(json['discount_amount']),
      gstPercent: toDouble(json['gst_percent']),
      gstAmount: toDouble(json['gst_amount']),
      advanceAmount: toDouble(json['advance_amount']),
      totalAmount: toDouble(json['total_amount']),
      paymentMethod: (json['payment_method'] ?? '-').toString(),
      status: (json['status'] ?? 'Active').toString(),
      isOverdue: json['is_overdue'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
