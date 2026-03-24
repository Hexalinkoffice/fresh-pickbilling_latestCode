import 'package:flutter/cupertino.dart';
import 'package:getwidget/components/toast/gf_toast.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AppUtil {

  static const String tokenKey = 'token';

  static showToast(BuildContext context, String msg) {
    GFToast.showToast(
      msg,
      context,
    );
  }

  static String sqlTimeConvertTo_hh_mm_a({required String inputDateTime}) {
    DateFormat outputFormat = DateFormat("hh:mm a"); // e.g., 02:35 PM

    try {
      DateTime parsedDateTime = DateTime.parse(inputDateTime);
      return outputFormat.format(parsedDateTime);
    } catch (e) {
      return 'Invalid time';
    }
  }

  static String sql_date_converter(String sqlDate) {
    var inputFormat = DateFormat("yy-MM-dd");
    var inputDate = inputFormat.parse(sqlDate);

    var outputFormat = DateFormat("dd/MM/yy");
    var outputDate = outputFormat.format(inputDate);
    return outputDate.toString();
  }

  static String sqlDateTimeConvertTo_dd_mm_yyy({required String inputDate}) {
    DateFormat outputFormat = DateFormat("dd-MM-yyy");

    DateTime parsedDate = DateTime.parse(inputDate);
    String formattedDate = outputFormat.format(parsedDate);

    return formattedDate;
  }

  static String changeDateFormat_dd_mm_yyyy_to_yyyy_mm_dd(String inputDate) {
    // Define the input and output date formats
    final DateFormat inputFormat = DateFormat('dd-MM-yyyy');
    final DateFormat outputFormat = DateFormat('yyyy-MM-dd');

    // Parse the input date
    DateTime date = inputFormat.parse(inputDate);

    // Format the date to the desired output format
    String formattedDate = outputFormat.format(date);

    return formattedDate;
  }


  static Future<String?> getToken() async {
    try {
      SharedPreferences storage = await SharedPreferences.getInstance();
      return storage.getString(tokenKey);
    } catch (e) {
      print("Error fetching token: $e");
      return null;
    }
  }

  static Future<void> setToken(String value) async {
    try {
      SharedPreferences storage = await SharedPreferences.getInstance();
      await storage.setString(tokenKey, value);
    } catch (e) {
      print("Error saving token: $e");
    }
  }

  static Future<void> removeToken() async {
    try {
      SharedPreferences storage = await SharedPreferences.getInstance();
      await storage.remove(tokenKey);
    } catch (e) {
      print("Error removing token: $e");
    }
  }

}