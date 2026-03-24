import 'package:flutter/material.dart';
import '../Model/PaymentModel.dart';
import '../Model/PurchaseModel.dart';
import '../Model/SupplierModel.dart';
import '../Services/ApiServices.dart';

class PurchaseProvider extends ChangeNotifier {
  List<Supplier> _suppliers = [];
  List<PurchaseBill> _purchases = [];
  List<PurchaseReturn> _returns = [];
  final Map<int, int> _stock = {}; // productId -> quantity in stock
  bool _loading = false;
  String? _error;

  List<Supplier> get suppliers => _suppliers;
  List<PurchaseBill> get purchases => _purchases;
  List<PurchaseReturn> get returns => _returns;
  bool get loading => _loading;
  String? get error => _error;

  double get totalSupplierCredit =>
      _suppliers.fold(0.0, (s, sup) => s + (sup.credit > 0 ? sup.credit : 0));

  int getStock(int productId) => _stock[productId] ?? 0;

  Future<void> fetchAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await Future.wait([
        _fetchSuppliers(),
        _fetchReturns(), // fetch returns before purchases so stock calc is correct
        _fetchPurchases(),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchSuppliers() async {
    try {
      _suppliers = await ApiService.fetchSuppliers();
    } catch (e) {
      debugPrint('fetchSuppliers error: $e');
    }
  }

  Future<void> _fetchPurchases() async {
    try {
      _purchases = await ApiService.fetchPurchases();
      _rebuildStock();
    } catch (e) {
      debugPrint('fetchPurchases error: $e');
    }
  }

  Future<void> _fetchReturns() async {
    try {
      _returns = await ApiService.fetchPurchaseReturns();
    } catch (e) {
      debugPrint('fetchPurchaseReturns error: $e');
    }
  }

  void _rebuildStock() {
    _stock.clear();
    for (final p in _purchases) {
      for (final item in p.items) {
        _stock[item.productId] = (_stock[item.productId] ?? 0) + item.quantity;
      }
    }
    for (final r in _returns) {
      for (final item in r.items) {
        final current = _stock[item.productId] ?? 0;
        _stock[item.productId] = (current - item.quantity).clamp(0, 999999);
      }
    }
  }

  // ─── Add Supplier ─────────────────────────────────────────────────────────

  Future<bool> addSupplier({
    required String name,
    required String phone,
    String? email,
    String? address,
    double openingCredit = 0,
  }) async {
    final data = {
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'credit': openingCredit,
    };
    try {
      await ApiService.addSupplier(data);
    } catch (_) {}

    _suppliers.add(Supplier(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name,
      phone: phone,
      email: email,
      address: address,
      credit: openingCredit,
    ));
    notifyListeners();
    return true;
  }

  // ─── Create Purchase ──────────────────────────────────────────────────────

  Future<bool> createPurchase({
    required Supplier supplier,
    required List<PurchaseBillItem> items,
    required PurchasePaymentType paymentType,
    required double paidAmount,
    PaymentMode? paymentMode,
    String? invoiceRef,
    String? notes,
  }) async {
    final total = items.fold(0.0, (s, i) => s + i.total);
    final data = {
      'supplier_id': supplier.id,
      'supplier_name': supplier.name,
      'supplier_phone': supplier.phone,
      'items': items.map((i) => i.toJson()).toList(),
      'total_amount': total,
      'paid_amount': paidAmount,
      'payment_mode': paymentMode?.name,
      'payment_type': paymentType.name,
      'invoice_ref': invoiceRef,
      'notes': notes,
    };
    try {
      await ApiService.createPurchase(data);
    } catch (_) {}

    final bill = PurchaseBill(
      id: DateTime.now().millisecondsSinceEpoch,
      supplierId: supplier.id,
      supplierName: supplier.name,
      supplierPhone: supplier.phone,
      items: List.from(items),
      totalAmount: total,
      paidAmount: paidAmount,
      paymentMode: paymentMode,
      paymentType: paymentType,
      date: DateTime.now(),
      invoiceRef: invoiceRef,
      notes: notes,
    );
    _purchases.insert(0, bill);

    // Update stock
    for (final item in items) {
      _stock[item.productId] = (_stock[item.productId] ?? 0) + item.quantity;
    }

    // Update supplier credit (amount we still owe)
    final creditAdded = total - paidAmount;
    final idx = _suppliers.indexWhere((s) => s.id == supplier.id);
    if (idx != -1) _suppliers[idx].credit += creditAdded;

    notifyListeners();
    return true;
  }

  // ─── Purchase Return ──────────────────────────────────────────────────────

  Future<bool> createReturn({
    required PurchaseBill original,
    required List<PurchaseBillItem> returnItems,
    required PaymentMode refundMode,
    String? notes,
  }) async {
    final total = returnItems.fold(0.0, (s, i) => s + i.total);
    final data = {
      'purchase_bill_id': original.id,
      'supplier_id': original.supplierId,
      'supplier_name': original.supplierName,
      'items': returnItems.map((i) => i.toJson()).toList(),
      'total_amount': total,
      'refund_mode': refundMode.name,
      'notes': notes,
    };
    try {
      await ApiService.createPurchaseReturn(data);
    } catch (_) {}

    _returns.insert(0, PurchaseReturn(
      id: DateTime.now().millisecondsSinceEpoch,
      purchaseBillId: original.id,
      supplierId: original.supplierId,
      supplierName: original.supplierName,
      items: List.from(returnItems),
      totalAmount: total,
      refundMode: refundMode,
      date: DateTime.now(),
      notes: notes,
    ));

    // Decrease stock
    for (final item in returnItems) {
      final current = _stock[item.productId] ?? 0;
      _stock[item.productId] = (current - item.quantity).clamp(0, 999999);
    }

    // Reduce supplier credit
    final idx = _suppliers.indexWhere((s) => s.id == original.supplierId);
    if (idx != -1) {
      _suppliers[idx].credit =
          (_suppliers[idx].credit - total).clamp(0, double.infinity);
    }

    notifyListeners();
    return true;
  }
}
