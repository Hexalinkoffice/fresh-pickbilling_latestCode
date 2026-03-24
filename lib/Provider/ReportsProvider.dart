import 'package:flutter/material.dart';
import '../Model/BillDerailsModel.dart';
import '../Model/BillModel.dart';
import '../Services/ApiServices.dart';

// ─── Enums & Data Classes ─────────────────────────────────────────────────────

enum ReportRange { week, month, lastMonth, all }

extension ReportRangeExt on ReportRange {
  String get label {
    switch (this) {
      case ReportRange.week:
        return 'Last 7 Days';
      case ReportRange.month:
        return 'This Month';
      case ReportRange.lastMonth:
        return 'Last Month';
      case ReportRange.all:
        return 'All Time';
    }
  }
}

class ItemSalesData {
  final String productName;
  int totalQty;
  double totalRevenue;

  ItemSalesData({
    required this.productName,
    required this.totalQty,
    required this.totalRevenue,
  });
}

// ─── Provider ─────────────────────────────────────────────────────────────────

class ReportsProvider extends ChangeNotifier {
  List<Bill> _bills = [];
  List<BillDetailItem> _allItems = [];
  bool _loading = false;
  bool _loadingItems = false;
  ReportRange _range = ReportRange.month;

  // Configurable rates
  double taxRate = 0.05; // 5% GST
  double costRatio = 0.65; // 65% cost → 35% profit margin

  bool get loading => _loading;
  bool get loadingItems => _loadingItems;
  bool get hasItemData => _allItems.isNotEmpty;
  ReportRange get range => _range;

  void setRange(ReportRange r) {
    _range = r;
    notifyListeners();
  }

  void setTaxRate(double rate) {
    taxRate = rate;
    notifyListeners();
  }

  void setCostRatio(double ratio) {
    costRatio = ratio;
    notifyListeners();
  }

  DateTime? _parse(String s) {
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  // ── Filtered Bills ──────────────────────────────────────────────────────────

  List<Bill> get filteredBills {
    final now = DateTime.now();
    final result = _bills.where((b) {
      final d = _parse(b.billDate);
      if (d == null) return _range == ReportRange.all;
      switch (_range) {
        case ReportRange.week:
          return now.difference(d).inDays <= 7;
        case ReportRange.month:
          return d.month == now.month && d.year == now.year;
        case ReportRange.lastMonth:
          final lm = now.month == 1
              ? DateTime(now.year - 1, 12)
              : DateTime(now.year, now.month - 1);
          return d.month == lm.month && d.year == lm.year;
        case ReportRange.all:
          return true;
      }
    }).toList();
    result.sort((a, b) {
      final da = _parse(a.billDate);
      final db = _parse(b.billDate);
      if (da == null || db == null) return 0;
      return db.compareTo(da);
    });
    return result;
  }

  // ── KPIs ────────────────────────────────────────────────────────────────────

  double get totalRevenue =>
      filteredBills.fold(0.0, (s, b) => s + b.total);
  double get totalTax => totalRevenue * taxRate;
  double get taxableAmount => totalRevenue / (1 + taxRate);
  double get estimatedCost => totalRevenue * costRatio;
  double get estimatedProfit => totalRevenue * (1 - costRatio);
  double get profitMarginPct =>
      totalRevenue > 0 ? (estimatedProfit / totalRevenue) * 100 : 0;
  int get totalBills => filteredBills.length;
  int get paidBills => filteredBills.where((b) => b.paid).length;
  int get pendingBills => totalBills - paidBills;

  // ── Daily Sales ─────────────────────────────────────────────────────────────

  List<MapEntry<String, double>> get dailySales {
    final map = <String, double>{};
    for (final b in filteredBills) {
      map[b.billDate] = (map[b.billDate] ?? 0) + b.total;
    }
    final entries = map.entries.toList()
      ..sort((a, b) {
        final da = _parse(a.key);
        final db = _parse(b.key);
        if (da == null || db == null) return 0;
        return db.compareTo(da);
      });
    return entries;
  }

  // ── Monthly Sales ────────────────────────────────────────────────────────────

  List<MapEntry<String, double>> get monthlySales {
    final map = <String, double>{};
    for (final b in _bills) {
      final d = _parse(b.billDate);
      if (d == null) continue;
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      map[key] = (map[key] ?? 0) + b.total;
    }
    return map.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
  }

  // ── Item-wise Sales ──────────────────────────────────────────────────────────

  List<ItemSalesData> get itemSales {
    final map = <String, ItemSalesData>{};
    for (final item in _allItems) {
      final name = item.product.name;
      if (map.containsKey(name)) {
        map[name]!.totalQty += item.quantity;
        map[name]!.totalRevenue += item.price * item.quantity;
      } else {
        map[name] = ItemSalesData(
          productName: name,
          totalQty: item.quantity,
          totalRevenue: item.price * item.quantity,
        );
      }
    }
    return map.values.toList()
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
  }

  // ── Category-wise Sales ──────────────────────────────────────────────────────

  List<MapEntry<String, double>> get categorySales {
    final map = <String, double>{};
    for (final item in _allItems) {
      // Use first word of product name as category
      final cat = item.product.name.split(' ').first;
      map[cat] = (map[cat] ?? 0) + item.price * item.quantity;
    }
    return map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  // ── Fetch ────────────────────────────────────────────────────────────────────

  Future<void> fetchReports() async {
    _loading = true;
    notifyListeners();
    try {
      _bills = await ApiService.fetchBillHistory();
    } catch (e) {
      debugPrint('fetchReports error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchItemDetails() async {
    if (_loadingItems || _allItems.isNotEmpty) return;
    _loadingItems = true;
    notifyListeners();
    try {
      final items = <BillDetailItem>[];
      for (final bill in _bills) {
        try {
          final res = await ApiService.fetchBillDetails(bill.id);
          items.addAll(res.bill.details);
        } catch (_) {}
      }
      _allItems = items;
    } catch (e) {
      debugPrint('fetchItemDetails error: $e');
    } finally {
      _loadingItems = false;
      notifyListeners();
    }
  }
}
