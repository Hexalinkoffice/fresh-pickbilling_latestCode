import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:fresh_pic_billing/Utils/NetworkUtils.dart';
import 'package:http/http.dart' as http;
import '../Model/BillDerailsModel.dart';
import '../Model/BillModel.dart';
import '../Model/CustomerModel.dart';
import '../Model/OrderModel.dart';
import '../Model/PaymentModel.dart';
import '../Model/ProductModel.dart';
import '../Model/PurchaseModel.dart';
import '../Model/SupplierModel.dart';
import '../Utils/AppUtils.dart';

class ApiService {
  static Future<List<Product>> fetchProducts() async {
    final response = await NetworkUtils.get(NetworkUtils.PRODUCT_URL);

    debugPrint("Status Code: ${response.statusCode}");
    debugPrint("Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

      if (jsonResponse['success'] == true) {
        final List productsJson = jsonResponse['data'];
        return productsJson.map((e) => Product.fromJson(e)).toList();
      } else {
        throw Exception("API returned success=false");
      }
    } else {
      throw Exception("Failed to load products: ${response.reasonPhrase}");
    }
  }

  static Future<Map<String, dynamic>?> addCustomer(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.CUSTOMER_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('addCustomer Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<List<CustomerModel>> fetchCustomers() async {
    final response = await NetworkUtils.get(NetworkUtils.CUSTOMER_URL);

    debugPrint("Status Code: ${response.statusCode}");
    debugPrint("Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

      if (jsonResponse['success'] == true) {
        final List customersJson = jsonResponse['data'];
        return customersJson.map((e) => CustomerModel.fromJson(e)).toList();
      } else {
        throw Exception("API returned success=false");
      }
    } else {
      throw Exception("Failed to load customers: ${response.reasonPhrase}");
    }
  }

  static Future<List<Bill>> fetchBillHistory() async {
    final response = await NetworkUtils.get(NetworkUtils.BILLDETAILS_URL);

    debugPrint("Status Code: ${response.statusCode}");
    debugPrint("Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

      if (jsonResponse['success'] == true) {
        final List billsJson = jsonResponse['data'];
        return billsJson.map((e) => Bill.fromJson(e)).toList();
      } else {
        throw Exception("API returned success=false");
      }
    } else {
      throw Exception("Failed to load bills: ${response.reasonPhrase}");
    }
  }

  static Future<BillDetailsResponse> fetchBillDetails(int billId) async {
    final response = await NetworkUtils.get(
      "${NetworkUtils.BILLDETAILS_URL}/$billId",
    );

    debugPrint("Status Code: ${response.statusCode}");
    debugPrint("Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

      if (jsonResponse['success'] == true) {
        return BillDetailsResponse.fromJson(jsonResponse);
      } else {
        throw Exception("API returned success=false");
      }
    } else {
      throw Exception("Failed to load bill details: ${response.reasonPhrase}");
    }
  }

  static Future<bool> updatePaymentStatus(int billId, int paid) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse("${NetworkUtils.BASE_URL}${NetworkUtils.BILLDETAILS_URL}/$billId/paid"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'paid': paid}),
    );

    debugPrint("Status Code: ${response.statusCode}");
    debugPrint("Response Body: ${response.body}");

    if (response.statusCode == 200) {
      return true;
    }
    return false;
  }

  // ---------- Shopping app orders (for Billing app: list, accept, reject) ----------

  static Future<List<ShoppingOrder>> fetchOrders() async {
    final response = await NetworkUtils.get(NetworkUtils.ORDERS_URL);

    debugPrint("Orders Status Code: ${response.statusCode}");
    debugPrint("Orders Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        final List ordersJson = jsonResponse['data'] ?? [];
        return ordersJson.map((e) => ShoppingOrder.fromJson(e as Map<String, dynamic>)).toList();
      }
      throw Exception("API returned success=false");
    }
    throw Exception("Failed to load orders: ${response.reasonPhrase}");
  }

  static Future<ShoppingOrderDetail> fetchOrderDetails(int orderId) async {
    final response = await NetworkUtils.get(
      "${NetworkUtils.ORDERS_URL}/$orderId",
    );

    debugPrint("Order detail Status Code: ${response.statusCode}");
    debugPrint("Order detail Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return ShoppingOrderDetail.fromJson(jsonResponse);
      }
      throw Exception("API returned success=false");
    }
    throw Exception("Failed to load order details: ${response.reasonPhrase}");
  }

  static Future<bool> acceptOrder(int orderId) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse("${NetworkUtils.BASE_URL}${NetworkUtils.ORDERS_URL}/$orderId/accept"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    debugPrint("Accept order Status: ${response.statusCode}");
    if (response.statusCode == 200 || response.statusCode == 204) return true;
    return false;
  }

  static Future<Map<String, dynamic>?> createBill(Map<String, dynamic> billData) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse("${NetworkUtils.BASE_URL}${NetworkUtils.BILLDETAILS_URL}"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(billData),
    );

    debugPrint("Create Bill Status Code: ${response.statusCode}");
    debugPrint("Create Bill Response Body: ${response.body}");

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ─── Payment & Credits ───────────────────────────────────────────────────────

  static Future<List<PaymentTransaction>> fetchPaymentHistory() async {
    final response = await NetworkUtils.get(NetworkUtils.PAYMENTS_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => PaymentTransaction.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load payment history');
  }

  static Future<List<CustomerCredit>> fetchCustomerCredits() async {
    final response = await NetworkUtils.get(NetworkUtils.CUSTOMER_CREDITS_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => CustomerCredit.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load customer credits');
  }

  static Future<List<SupplierPayment>> fetchSupplierPayments() async {
    final response =
        await NetworkUtils.get(NetworkUtils.SUPPLIER_PAYMENTS_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => SupplierPayment.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load supplier payments');
  }

  static Future<Map<String, dynamic>?> recordPayment(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.PAYMENTS_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('recordPayment Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> recordSupplierPayment(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse(
          '${NetworkUtils.BASE_URL}${NetworkUtils.SUPPLIER_PAYMENTS_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('recordSupplierPayment Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ─── Purchase ────────────────────────────────────────────────────────────────

  static Future<List<Supplier>> fetchSuppliers() async {
    final response = await NetworkUtils.get(NetworkUtils.SUPPLIERS_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => Supplier.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load suppliers');
  }

  static Future<List<PurchaseBill>> fetchPurchases() async {
    final response = await NetworkUtils.get(NetworkUtils.PURCHASES_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => PurchaseBill.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load purchases');
  }

  static Future<List<PurchaseReturn>> fetchPurchaseReturns() async {
    final response =
        await NetworkUtils.get(NetworkUtils.PURCHASE_RETURNS_URL);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['success'] == true) {
        return (json['data'] as List)
            .map((e) => PurchaseReturn.fromJson(e))
            .toList();
      }
    }
    throw Exception('Failed to load purchase returns');
  }

  static Future<Map<String, dynamic>?> addSupplier(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.SUPPLIERS_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> createPurchase(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.PURCHASES_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('createPurchase Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> createPurchaseReturn(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse(
          '${NetworkUtils.BASE_URL}${NetworkUtils.PURCHASE_RETURNS_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('createPurchaseReturn Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  // ─── Products CRUD ───────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> addProduct(
      Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.PRODUCT_URL}'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    debugPrint('addProduct Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> updateProduct(
      int id, Map<String, dynamic> data) async {
    String? token = await AppUtil.getToken();
    // Server has POST products/{id} route specifically for Flutter
    // (PUT can be unreliable on mobile). Adds _method:PUT so Laravel
    // routes it to ProductController@update.
    final response = await http.post(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.PRODUCT_URL}/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({...data, '_method': 'PUT'}),
    );
    debugPrint('updateProduct Status: ${response.statusCode}');
    debugPrint('updateProduct Body: ${response.body}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<bool> deleteProduct(int id) async {
    String? token = await AppUtil.getToken();
    final response = await http.delete(
      Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.PRODUCT_URL}/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    debugPrint('deleteProduct Status: ${response.statusCode}');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  static Future<bool> rejectOrder(int orderId) async {
    String? token = await AppUtil.getToken();
    final response = await http.post(
      Uri.parse("${NetworkUtils.BASE_URL}${NetworkUtils.ORDERS_URL}/$orderId/reject"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    debugPrint("Reject order Status: ${response.statusCode}");
    if (response.statusCode == 200 || response.statusCode == 204) return true;
    return false;
  }
}
