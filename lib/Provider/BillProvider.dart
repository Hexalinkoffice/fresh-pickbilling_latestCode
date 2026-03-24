import 'package:flutter/material.dart';
import '../Model/BillModel.dart';
import '../Services/ApiServices.dart';

class BillProvider extends ChangeNotifier {
  List<Bill> _bills = [];
  final List<HoldBill> _holdBills = [];
  bool _loading = false;
  String? _error;
  int _invoiceSeq = 1;

  List<Bill> get bills => _bills;
  List<HoldBill> get holdBills => List.unmodifiable(_holdBills);
  bool get loading => _loading;
  String? get error => _error;
  int get holdCount => _holdBills.length;

  // ── Invoice number ────────────────────────────────────────────────────────

  String generateInvoiceNo() {
    final now = DateTime.now();
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final seq = _invoiceSeq.toString().padLeft(4, '0');
    _invoiceSeq++;
    return 'INV-$date-$seq';
  }

  // ── Hold / Resume ─────────────────────────────────────────────────────────

  void holdBill(HoldBill bill) {
    // Replace if same invoice already held (re-hold after edit)
    final idx = _holdBills.indexWhere((h) => h.invoiceNo == bill.invoiceNo);
    if (idx != -1) {
      _holdBills[idx] = bill;
    } else {
      _holdBills.add(bill);
    }
    notifyListeners();
  }

  void removeHoldBill(String invoiceNo) {
    _holdBills.removeWhere((h) => h.invoiceNo == invoiceNo);
    notifyListeners();
  }

  // ── Bill history ──────────────────────────────────────────────────────────

  Future<void> fetchBillHistory() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _bills = await ApiService.fetchBillHistory();
    } catch (e) {
      _error = e.toString();
    }

    _loading = false;
    notifyListeners();
  }
}
