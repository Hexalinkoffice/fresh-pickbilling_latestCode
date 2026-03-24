import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'AppUtils.dart';

class NetworkUtils {
  static String? token;

  // static const String BASE_URL = "https://mobilepos.hexalinks.in/api/";
  static const String BASE_URL = "http://192.168.20.7:8000/api/";

  static const String LOGIN_URL = "login"; 

  static const String PRODUCT_URL = "products";

  static const String CUSTOMER_URL = "customers";

  static const String BILLDETAILS_URL = "billdetails";

  /// Shopping app orders - list, detail, accept, reject. Adjust path if your backend uses different URL.
  static const String ORDERS_URL = "orders";

  static const String PAYMENTS_URL = "payments";
  static const String CUSTOMER_CREDITS_URL = "customer-credits";
  static const String SUPPLIER_PAYMENTS_URL = "supplier-payments";

  static const String SUPPLIERS_URL = "suppliers";
  static const String PURCHASES_URL = "purchases";
  static const String PURCHASE_RETURNS_URL = "purchase-returns";
  static const String BILL_URL = "bill_save";


  static Future<http.Response> get(String uri,
      {Map<String, dynamic>? body}) async {
    try {
      token = await AppUtil.getToken();
      Map<String, String> headers = {};
      if (token != null) {
        headers = {
          'Content-Type': 'application/x-www-form-urlencoded',
          HttpHeaders.authorizationHeader: 'Bearer ' + token!
        };
      } else {
        headers = {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json'
        };
      }

      debugPrint(headers.toString());

      var url;
      if (body != null) {
        String queryString = Uri(queryParameters: body).query;
        var requestUrl = BASE_URL + uri + '?' + queryString;
        debugPrint(requestUrl);
        url = Uri.parse(requestUrl);
      } else {
        url = Uri.parse(BASE_URL + uri);
      }
      final response = await http.get(url, headers: headers);

      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      throw e;
    }
  }

  static Future<http.Response> post(String uri, {body}) async {
    try {
      token = await AppUtil.getToken();
      debugPrint("Token retrieved: " + (token ?? "No token found"));
      Map<String, String> headers = {};
      if (token != null) {
        headers = {
          'Content-Type': 'application/x-www-form-urlencoded',
          HttpHeaders.authorizationHeader: 'Bearer ' + token!
        };
      } else {
        headers = {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json'
        };
      }
      debugPrint(headers.toString());
      var url = Uri.parse(BASE_URL + uri);
      debugPrint(body.toString());
      final response = await http.post(url, headers: headers, body: body);
      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      throw e;
    }
  }
}
