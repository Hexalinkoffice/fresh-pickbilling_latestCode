import 'ProductModel.dart';

// ─── Hold Bill (in-memory, session-scoped) ────────────────────────────────────

class HoldBill {
  final String invoiceNo;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String customerId;
  final List<Map<String, dynamic>> itemsData; // serialised _Item list
  final double billDiscountPct;
  final double gstPct;
  final double cashAmt;
  final double upiAmt;
  final double cardAmt;
  final double bankAmt;
  final DateTime holdAt;

  HoldBill({
    required this.invoiceNo,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.customerId,
    required this.itemsData,
    required this.billDiscountPct,
    required this.gstPct,
    this.cashAmt = 0,
    this.upiAmt  = 0,
    this.cardAmt = 0,
    this.bankAmt = 0,
    required this.holdAt,
  });

  int get itemCount => itemsData.length;
  double get totalPaid => cashAmt + upiAmt + cardAmt + bankAmt;

  double get approxTotal {
    double sub = itemsData.fold(0.0, (s, m) {
      final qty   = (m['qty'] as num?)?.toDouble() ?? 1;
      final price = (m['unitPrice'] as num?)?.toDouble() ?? 0;
      final disc  = (m['itemDiscountPct'] as num?)?.toDouble() ?? 0;
      return s + qty * price * (1 - disc / 100);
    });
    final afterBillDisc = sub * (1 - billDiscountPct / 100);
    return afterBillDisc * (1 + gstPct / 100);
  }
}

// ─── API response models ───────────────────────────────────────────────────────

class BillResponse {
  final Bill bill;
  final List<BillDetail> billDetails;
  final String message;

  BillResponse({
    required this.bill,
    required this.billDetails,
    required this.message,
  });

  factory BillResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return BillResponse(
      bill: Bill.fromJson(data['bill']),
      billDetails: (data['bill_details'] as List<dynamic>)
          .map((e) => BillDetail.fromJson(e))
          .toList(),
      message: json['message'] ?? '',
    );
  }
}

class Bill {
  final int id;
  final String name;
  final String phoneNo;
  final String billDate;
  final double total;
  final int branchId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool paid;
  final List<BillDetail> details;

  Bill({
    required this.id,
    required this.name,
    required this.phoneNo,
    required this.billDate,
    required this.total,
    required this.branchId,
    required this.createdAt,
    required this.updatedAt,
    required this.paid,
    this.details = const [],
  });

  factory Bill.fromJson(Map<String, dynamic> json) {
    return Bill(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      phoneNo: json['phone_no'] ?? '',
      billDate: json['bill_date'] ?? '',
      total: double.tryParse(json['total']?.toString() ?? '0') ?? 0.0,
      branchId: int.tryParse(json['branch_id']?.toString() ?? '0') ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at']) ?? DateTime.now()
          : DateTime.now(),
      paid: json['paid'] == true || json['paid'] == 1,
      details: json['bill_details'] != null
          ? (json['bill_details'] as List)
              .map((e) => BillDetail.fromJson(e))
              .toList()
          : [],
    );
  }
}

class BillDetail {
  final int id;
  final int billId;
  final int productId;
  final int quantity;
  final double price;
  final Product product;

  BillDetail({
    required this.id,
    required this.billId,
    required this.productId,
    required this.quantity,
    required this.price,
    required this.product,
  });

  factory BillDetail.fromJson(Map<String, dynamic> json) {
    return BillDetail(
      id: json['id'] ?? 0,
      billId: json['bill_id'] ?? 0,
      productId: json['product_id'] ?? 0,
      quantity: json['quantity'] ?? 0,
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      product: json['product'] != null
          ? Product.fromJson(json['product'])
          : Product(id: 0, name: '', sellingPrice: 0),
    );
  }
}
