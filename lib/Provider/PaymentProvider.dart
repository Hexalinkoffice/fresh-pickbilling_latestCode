import 'package:flutter/material.dart';
import '../Model/PaymentModel.dart';
import '../Services/ApiServices.dart';

class PaymentProvider extends ChangeNotifier {
  List<PaymentTransaction> _transactions = [];
  List<CustomerCredit> _customerCredits = [];
  List<SupplierPayment> _supplierPayments = [];
  bool _loading = false;
  String? _error;

  List<PaymentTransaction> get transactions => _transactions;
  List<PaymentTransaction> get payments =>
      _transactions.where((t) => t.type == TransactionType.payment).toList();
  List<PaymentTransaction> get refunds =>
      _transactions.where((t) => t.type == TransactionType.refund).toList();
  List<CustomerCredit> get customerCredits => _customerCredits;
  List<SupplierPayment> get supplierPayments => _supplierPayments;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await Future.wait([
        _fetchTransactions(),
        _fetchCustomerCredits(),
        _fetchSupplierPayments(),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchTransactions() async {
    try {
      _transactions = await ApiService.fetchPaymentHistory();
    } catch (e) {
      debugPrint('fetchPaymentHistory error: $e');
    }
  }

  Future<void> _fetchCustomerCredits() async {
    try {
      _customerCredits = await ApiService.fetchCustomerCredits();
    } catch (e) {
      debugPrint('fetchCustomerCredits error: $e');
    }
  }

  Future<void> _fetchSupplierPayments() async {
    try {
      _supplierPayments = await ApiService.fetchSupplierPayments();
    } catch (e) {
      debugPrint('fetchSupplierPayments error: $e');
    }
  }

  Future<bool> recordPayment({
    required String customerName,
    required String customerPhone,
    required double totalAmount,
    required List<PaymentSplit> splits,
    int? billId,
    String? notes,
  }) async {
    final paidAmount = splits.fold(0.0, (s, e) => s + e.amount);
    final data = {
      'bill_id': billId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'splits': splits.map((s) => s.toJson()).toList(),
      'type': 'payment',
      'notes': notes,
    };
    try {
      await ApiService.recordPayment(data);
    } catch (_) {
      // Proceed with optimistic local update even if API unavailable
    }

    final tx = PaymentTransaction(
      id: DateTime.now().millisecondsSinceEpoch,
      billId: billId,
      customerName: customerName,
      customerPhone: customerPhone,
      totalAmount: totalAmount,
      paidAmount: paidAmount,
      splits: splits,
      type: TransactionType.payment,
      status: PaymentStatus.completed,
      date: DateTime.now(),
      notes: notes,
    );
    _transactions.insert(0, tx);

    // Update matching customer credit
    final idx = _customerCredits.indexWhere((c) => c.phone == customerPhone);
    if (idx != -1) {
      final existing = _customerCredits[idx];
      _customerCredits[idx] = CustomerCredit(
        customerId: existing.customerId,
        name: existing.name,
        phone: existing.phone,
        creditBalance: existing.creditBalance - paidAmount,
        lastTransaction: DateTime.now(),
      );
    }
    notifyListeners();
    return true;
  }

  Future<bool> recordRefund({
    required PaymentTransaction original,
    required double refundAmount,
    required PaymentMode mode,
    String? notes,
  }) async {
    final data = {
      'bill_id': original.billId,
      'customer_name': original.customerName,
      'customer_phone': original.customerPhone,
      'total_amount': refundAmount,
      'paid_amount': refundAmount,
      'splits': [PaymentSplit(mode: mode, amount: refundAmount).toJson()],
      'type': 'refund',
      'notes': notes,
    };
    try {
      await ApiService.recordPayment(data);
    } catch (_) {}

    final tx = PaymentTransaction(
      id: DateTime.now().millisecondsSinceEpoch,
      billId: original.billId,
      customerName: original.customerName,
      customerPhone: original.customerPhone,
      totalAmount: refundAmount,
      paidAmount: refundAmount,
      splits: [PaymentSplit(mode: mode, amount: refundAmount)],
      type: TransactionType.refund,
      status: PaymentStatus.completed,
      date: DateTime.now(),
      notes: notes,
    );
    _transactions.insert(0, tx);
    notifyListeners();
    return true;
  }

  Future<bool> recordSupplierPayment({
    required int supplierId,
    required String supplierName,
    required String supplierPhone,
    required double amount,
    required PaymentMode mode,
    String? invoiceRef,
    String? notes,
  }) async {
    final data = {
      'supplier_id': supplierId,
      'supplier_name': supplierName,
      'supplier_phone': supplierPhone,
      'amount': amount,
      'mode': mode.name,
      'invoice_ref': invoiceRef,
      'notes': notes,
    };
    try {
      await ApiService.recordSupplierPayment(data);
    } catch (_) {}

    final sp = SupplierPayment(
      id: DateTime.now().millisecondsSinceEpoch,
      supplierId: supplierId,
      supplierName: supplierName,
      supplierPhone: supplierPhone,
      amount: amount,
      mode: mode,
      status: PaymentStatus.completed,
      date: DateTime.now(),
      invoiceRef: invoiceRef,
      notes: notes,
    );
    _supplierPayments.insert(0, sp);
    notifyListeners();
    return true;
  }
}
