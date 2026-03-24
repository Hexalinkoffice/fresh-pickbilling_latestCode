import 'package:flutter/material.dart';
import 'package:fresh_pic_billing/Services/ApiServices.dart';
import '../Model/CustomerModel.dart';

class CustomerProvider with ChangeNotifier {
  List<CustomerModel> _customers = [];
  bool _loading = false;

  List<CustomerModel> get customers => _customers;
  bool get loading => _loading;

  Future<void> fetchCustomers() async {
    _loading = true;
    notifyListeners();

    try {
      _customers = await ApiService.fetchCustomers();
    } catch (e) {
      debugPrint("Error fetching customers: $e");
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> addCustomer({
    required String name,
    required String phone,
    String? email,
  }) async {
    final data = {
      'name': name,
      'phone': phone,
      'email': email ?? '',
      'latitude': '',
      'longitude': '',
    };
    try {
      await ApiService.addCustomer(data);
    } catch (_) {}

    _customers.add(CustomerModel(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name,
      phone: phone,
      email: email ?? '',
      latitude: '',
      longitude: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
    notifyListeners();
    return true;
  }
}
