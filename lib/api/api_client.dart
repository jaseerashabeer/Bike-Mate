import 'dart:convert';
import 'package:http/http.dart' as http;
import '../auth_storage.dart';
import '../constants.dart';
import '../app_mode.dart';

class ApiClient {
  /// LOGIN
static Future<Map<String, dynamic>> login({
  required String username,
  required String password,
  required String branchCode,
}) async {
  try {
    final response = await http.post(
      Uri.parse(AppConstants.baseUrl + AppConstants.login),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "username": username,
        "password": password,
        "branch_code": branchCode,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data["success"] == true) {
      await AuthStorage.saveToken(data["access_token"]);
      await AppMode.set(data["business_mode"]?.toString());
    }

    return data;
    
  } catch (e, stacktrace) {
    // This will print the actual error to your VS Code Debug Console
    print("--- LOGIN FAILED ---");
    print("Error: $e");
    print("Stacktrace: $stacktrace");
    
    // Return a map so your UI can still show an error message
    return {
      "success": false, 
      "message": "Connection error: $e"
    };
  }
}

  /// AUTH HEADER
  static Future<Map<String, String>> _headers() async {
    final token = await AuthStorage.getToken();

    return {
      "Content-Type": "application/json",
      "Authorization": "Bearer $token",
    };
  }

  /// PROFILE
  static Future<Map<String, dynamic>> getProfile() async {
    final response = await http.get(
      Uri.parse(AppConstants.baseUrl + AppConstants.profile),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body);
    if (data is Map<String, dynamic> && data.containsKey("business_mode")) {
      await AppMode.set(data["business_mode"]?.toString());
    }
    return data;
  }

  /// DASHBOARD
  static Future<Map<String, dynamic>> getDashboard({
    String fromDate = "",
    String toDate = "",
  }) async {
    final query = <String, String>{};
    if (fromDate.isNotEmpty) query["from_date"] = fromDate;
    if (toDate.isNotEmpty) query["to_date"] = toDate;

    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.dashboard)
        .replace(queryParameters: query.isEmpty ? null : query);

    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    return jsonDecode(response.body);
  }

  /// VEHICLES (legacy, kept for backward compatibility)
  static Future<List<dynamic>> getVehicles() async {
    final response = await http.get(
      Uri.parse(
        AppConstants.baseUrl +
            "${AppConstants.vehicles}?status=all",
      ),
      headers: await _headers(),
    );

    return jsonDecode(response.body);
  }

  /// INVENTORY (vehicles / sold tabs, with filters)
  static Future<Map<String, dynamic>> getInventory({
    String tab = "vehicles", // "vehicles" | "sold"
    String status = "",
    String search = "",
    String fromDate = "",
    String toDate = "",
  }) async {
    final query = <String, String>{
      "tab": tab,
      if (status.isNotEmpty) "status": status,
      if (search.isNotEmpty) "q": search,
      if (fromDate.isNotEmpty) "from_date": fromDate,
      if (toDate.isNotEmpty) "to_date": toDate,
    };

    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.vehicles)
        .replace(queryParameters: query);

    try {
      final response = await http.get(uri, headers: await _headers());

      if (response.statusCode == 401 || response.statusCode == 422) {
        return {
          "success": false,
          "vehicles": [],
          "error": "Session expired or invalid (HTTP ${response.statusCode}). Please log in again.",
        };
      }

      if (response.statusCode != 200) {
        return {
          "success": false,
          "vehicles": [],
          "error": "Server error (HTTP ${response.statusCode}): ${response.body}",
        };
      }

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {
        "success": false,
        "vehicles": [],
        "error": "Unexpected response shape: ${response.body}",
      };
    } catch (e) {
      return {
        "success": false,
        "vehicles": [],
        "error": "Network error: $e (check baseUrl in constants.dart is reachable from this device)",
      };
    }
  }

  /// ADD VEHICLE (Updated with explicit properties mapping to your SSMS schema fields)
  static Future<Map<String, dynamic>> addVehicle({
    String vehicleName = "",
    String vehicleNumber = "",
    String modelYear = "",
    String status = "",
    String owners = "",
    String registrationNo = "",
    String rcNumber = "",
    String kmsDriven = "",
    String insuranceDate = "",
    String insuranceStartDate = "",
    String insuranceEndDate = "",
    String rcBookStartDate = "",
    String rcBookEndDate = "",
    String purchaseDate = "",
    String purchaseSettlementStatus = "",
    String purchasePaidAmount = "",
    String purchasePaymentMode = "",
    String purchasePaidAt = "",
    String purchasePrice = "",
    String sellingPrice = "",
    String purchaseMode = "",
    String purchaseCustomerName = "",
    String purchaseCustomerPhone = "",
    String purchaseCustomerId = "",
    String purchaseCustomerAddress = "",
    String purchaseReference = "",
    List<String> photoPaths = const [],
  } ) async {
    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.vehicles);

    try {
      final request = http.MultipartRequest("POST", uri);

      final token = await AuthStorage.getToken();
      request.headers["Authorization"] = "Bearer $token";

      // Package everything cleanly to send over HTTP form fields matching your Python setup
      request.fields.addAll({
        "vehicle_name": vehicleName,
        "vehicle_number": vehicleNumber,
        "model_year": modelYear,
        "status": status,
        "owners": owners,
        "registration_no": registrationNo,
        "rc_number": rcNumber,
        "kms_driven": kmsDriven,
        "insurance_date": insuranceDate,
        "insurance_start_date": insuranceStartDate,
        "insurance_end_date": insuranceEndDate,
        "rc_book_start_date": rcBookStartDate,
        "rc_book_end_date": rcBookEndDate,
        "purchase_date": purchaseDate,
        "purchase_settlement_status": purchaseSettlementStatus,
        "purchase_paid_amount": purchasePaidAmount,
        "purchase_payment_mode": purchasePaymentMode,
        "purchase_paid_at": purchasePaidAt,
        "purchase_price": purchasePrice,
        "selling_price": sellingPrice,
        "purchase_mode": purchaseMode,
        "purchase_customer_name": purchaseCustomerName,
        "purchase_customer_phone": purchaseCustomerPhone,
        "purchase_customer_id": purchaseCustomerId,
        "purchase_customer_address": purchaseCustomerAddress,
        "purchase_reference": purchaseReference,
      });

      // Attach up to 4 device photos
      for (final path in photoPaths.take(4)) {
        request.files.add(await http.MultipartFile.fromPath("photo", path));
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 401 || response.statusCode == 422) {
        return {
          "success": false,
          "message": "Session expired or invalid (HTTP ${response.statusCode}). Please log in again.",
        };
      }

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {
        "success": false,
        "message": "Unexpected response: ${response.body}",
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Network error: $e",
      };
    }
  }

  /// SELL VEHICLE
  static Future<Map<String, dynamic>> sellVehicle({
    required int vehicleId,
    required String customerName,
    required String customerPhone,
    required String customerIdentifier,
    String customerAddress = "",
    required double sellingPrice,
    double discountAmount = 0,
    double gstPercent = 0,
    double advanceAmount = 0,
    String paymentMethod = "Cash",
    String deliveryDate = "",
  }) async {
    final uri = Uri.parse(
        "${AppConstants.baseUrl}${AppConstants.vehicles}/$vehicleId/sell");
    try {
      final response = await http.post(
        uri,
        headers: {
          ...await _headers(),
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "customer_name": customerName,
          "customer_phone": customerPhone,
          "customer_identifier": customerIdentifier,
          "customer_address": customerAddress,
          "selling_price": sellingPrice.toString(),
          "discount_amount": discountAmount.toString(),
          "gst_percent": gstPercent.toString(),
          "advance_amount": advanceAmount.toString(),
          "payment_method": paymentMethod,
          if (deliveryDate.isNotEmpty) "delivery_date": deliveryDate,
        }),
      );
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "message": "Session expired. Please log in again."};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "message": "Unexpected response"};
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  /// VEHICLE DETAIL
  static Future<Map<String, dynamic>> getVehicleDetail(int vehicleId) async {
    final uri = Uri.parse("${AppConstants.baseUrl}${AppConstants.vehicles}/$vehicleId");
    try {
      final response = await http.get(uri, headers: await _headers());
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "error": "Session expired (HTTP ${response.statusCode})"};
      }
      if (response.statusCode == 404) {
        return {"success": false, "error": "Vehicle not found"};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "error": "Unexpected response"};
    } catch (e) {
      return {"success": false, "error": "Network error: $e"};
    }
  }
  //SALES LIST
    static Future<Map<String, dynamic>> getSales({
    String search = "",
    String fromDate = "",
    String toDate = "",
  }) async {
    final query = <String, String>{
      if (search.isNotEmpty) "q": search,
      if (fromDate.isNotEmpty) "from_date": fromDate,
      if (toDate.isNotEmpty) "to_date": toDate,
    };

final uri = Uri.parse("${AppConstants.baseUrl}/api/sales")
    .replace(queryParameters: query);

    try {
      final response = await http.get(uri, headers: await _headers());

      if (response.statusCode == 401 || response.statusCode == 422) {
        return {
          "success": false,
          "sales": [],
          "error": "Session expired or invalid (HTTP ${response.statusCode}). Please log in again.",
        };
      }

      if (response.statusCode != 200) {
        return {
          "success": false,
          "sales": [],
          "error": "Server error (HTTP ${response.statusCode}): ${response.body}",
        };
      }

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {
        "success": false,
        "sales": [],
        "error": "Unexpected response shape: ${response.body}",
      };
    } catch (e) {
      return {
        "success": false,
        "sales": [],
        "error": "Network error: $e",
      };
    }
  }

    /// SALE DETAIL
  static Future<Map<String, dynamic>> getSaleDetail({
  required int saleId,
}) async {
  final uri = Uri.parse(
    "${AppConstants.baseUrl}/api/sales/$saleId",
  );

  try {
    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      return {
        "success": false,
        "error": "Failed to load sale details",
      };
    }

    return jsonDecode(response.body);
  } catch (e) {
    return {
      "success": false,
      "error": e.toString(),
    };
  }
}

  /// EXPENSES LIST
  static Future<Map<String, dynamic>> getExpenses({
    String kind = "", // "" | "expense" | "salary"
    String search = "",
    String fromDate = "",
    String toDate = "",
  }) async {
    final query = <String, String>{
      if (kind.isNotEmpty) "kind": kind,
      if (search.isNotEmpty) "q": search,
      if (fromDate.isNotEmpty) "from_date": fromDate,
      if (toDate.isNotEmpty) "to_date": toDate,
    };

    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.expenses)
        .replace(queryParameters: query);

    try {
      final response = await http.get(uri, headers: await _headers());

      if (response.statusCode == 401 || response.statusCode == 422) {
        return {
          "success": false,
          "expenses": [],
          "error": "Session expired or invalid (HTTP ${response.statusCode}). Please log in again.",
        };
      }

      if (response.statusCode != 200) {
        return {
          "success": false,
          "expenses": [],
          "error": "Server error (HTTP ${response.statusCode}): ${response.body}",
        };
      }

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {
        "success": false,
        "expenses": [],
        "error": "Unexpected response shape: ${response.body}",
      };
    } catch (e) {
      return {
        "success": false,
        "expenses": [],
        "error": "Network error: $e",
      };
    }
  }

  /// ADD EXPENSE (misc expense)
  static Future<Map<String, dynamic>> addExpense({
    required String expenseName,
    required double expenseAmount,
  }) async {
    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.expenses);
    try {
      final response = await http.post(
        uri,
        headers: {
          ...await _headers(),
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "is_salary": false,
          "expense_name": expenseName,
          "expense_amount": expenseAmount.toString(),
        }),
      );
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "message": "Session expired. Please log in again."};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "message": "Unexpected response"};
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  /// ADD SALARY PAYMENT
  static Future<Map<String, dynamic>> addSalary({
    required String staffNo,
    required double salaryAmount,
    String shiftNo = "-",
  }) async {
    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.expenses);
    try {
      final response = await http.post(
        uri,
        headers: {
          ...await _headers(),
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "is_salary": true,
          "staff_no": staffNo,
          "salary_amount": salaryAmount.toString(),
          "shift_no": shiftNo,
        }),
      );
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "message": "Session expired. Please log in again."};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "message": "Unexpected response"};
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  /// RENT OUT VEHICLE
  static Future<Map<String, dynamic>> rentVehicle({
    required int vehicleId,
    required String customerName,
    required String customerPhone,
    required String customerIdentifier,
    String customerAddress = "",
    String rateType = "daily", // hourly | daily | weekly
    required double rateAmount,
    required double durationUnits,
    String rentalStartDate = "",
    String rentalEndDate = "",
    double securityDeposit = 0,
    double discountAmount = 0,
    double gstPercent = 0,
    double advanceAmount = 0,
    String paymentMethod = "Cash",
  }) async {
    final uri = Uri.parse(
        "${AppConstants.baseUrl}${AppConstants.vehicles}/$vehicleId/rent");
    try {
      final response = await http.post(
        uri,
        headers: {
          ...await _headers(),
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "customer_name": customerName,
          "customer_phone": customerPhone,
          "customer_identifier": customerIdentifier,
          "customer_address": customerAddress,
          "rate_type": rateType,
          "rate_amount": rateAmount.toString(),
          "duration_units": durationUnits.toString(),
          if (rentalStartDate.isNotEmpty) "rental_start_date": rentalStartDate,
          if (rentalEndDate.isNotEmpty) "rental_end_date": rentalEndDate,
          "security_deposit": securityDeposit.toString(),
          "discount_amount": discountAmount.toString(),
          "gst_percent": gstPercent.toString(),
          "advance_amount": advanceAmount.toString(),
          "payment_method": paymentMethod,
        }),
      );
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "message": "Session expired. Please log in again."};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "message": "Unexpected response"};
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  /// RETURN RENTED VEHICLE
  static Future<Map<String, dynamic>> returnRental({
    required int rentalId,
    String actualReturnDate = "",
    double? lateFee,
    double extraCharges = 0,
    double? depositRefunded,
  }) async {
    final uri = Uri.parse("${AppConstants.baseUrl}${AppConstants.rentals}/$rentalId/return");
    try {
      final response = await http.post(
        uri,
        headers: {
          ...await _headers(),
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          if (actualReturnDate.isNotEmpty) "actual_return_date": actualReturnDate,
          if (lateFee != null) "late_fee": lateFee.toString(),
          "extra_charges": extraCharges.toString(),
          if (depositRefunded != null) "deposit_refunded": depositRefunded.toString(),
        }),
      );
      if (response.statusCode == 401 || response.statusCode == 422) {
        return {"success": false, "message": "Session expired. Please log in again."};
      }
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {"success": false, "message": "Unexpected response"};
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  /// RENTALS LIST
  static Future<Map<String, dynamic>> getRentals({
    String search = "",
    String status = "",
    String fromDate = "",
    String toDate = "",
  }) async {
    final query = <String, String>{
      if (search.isNotEmpty) "q": search,
      if (status.isNotEmpty) "status": status,
      if (fromDate.isNotEmpty) "from_date": fromDate,
      if (toDate.isNotEmpty) "to_date": toDate,
    };

    final uri = Uri.parse(AppConstants.baseUrl + AppConstants.rentals)
        .replace(queryParameters: query.isEmpty ? null : query);

    try {
      final response = await http.get(uri, headers: await _headers());

      if (response.statusCode == 401 || response.statusCode == 422) {
        return {
          "success": false,
          "rentals": [],
          "error": "Session expired or invalid (HTTP ${response.statusCode}). Please log in again.",
        };
      }

      if (response.statusCode != 200) {
        return {
          "success": false,
          "rentals": [],
          "error": "Server error (HTTP ${response.statusCode}): ${response.body}",
        };
      }

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {
        "success": false,
        "rentals": [],
        "error": "Unexpected response shape: ${response.body}",
      };
    } catch (e) {
      return {
        "success": false,
        "rentals": [],
        "error": "Network error: $e",
      };
    }
  }

  /// RENTAL DETAIL
  static Future<Map<String, dynamic>> getRentalDetail({
    required int rentalId,
  }) async {
    final uri = Uri.parse("${AppConstants.baseUrl}${AppConstants.rentals}/$rentalId");
    try {
      final response = await http.get(uri, headers: await _headers());
      if (response.statusCode != 200) {
        return {
          "success": false,
          "error": "Failed to load rental details",
        };
      }
      return jsonDecode(response.body);
    } catch (e) {
      return {
        "success": false,
        "error": e.toString(),
      };
    }
  }

}