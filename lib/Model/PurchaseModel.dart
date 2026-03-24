import 'PaymentModel.dart';

// ─── Purchase Bill Item ───────────────────────────────────────────────────────

class PurchaseBillItem {
  final int productId;
  final String productName;
  int quantity;
  double unitPrice;

  PurchaseBillItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_price': unitPrice,
      };

  factory PurchaseBillItem.fromJson(Map<String, dynamic> j) => PurchaseBillItem(
        productId: j['product_id'],
        productName: j['product_name'] ?? '',
        quantity: j['quantity'],
        unitPrice: double.tryParse(j['unit_price'].toString()) ?? 0,
      );
}

// ─── Purchase Payment Type ────────────────────────────────────────────────────

enum PurchasePaymentType { full, partial, credit }

extension PurchasePaymentTypeExt on PurchasePaymentType {
  String get label {
    switch (this) {
      case PurchasePaymentType.full:
        return 'Full Payment';
      case PurchasePaymentType.partial:
        return 'Partial Payment';
      case PurchasePaymentType.credit:
        return 'Credit (Pay Later)';
    }
  }
}

// ─── Purchase Bill ────────────────────────────────────────────────────────────

class PurchaseBill {
  final int id;
  final int supplierId;
  final String supplierName;
  final String supplierPhone;
  final List<PurchaseBillItem> items;
  final double totalAmount;
  final double paidAmount;
  final PaymentMode? paymentMode; // null when credit
  final PurchasePaymentType paymentType;
  final DateTime date;
  final String? invoiceRef;
  final String? notes;

  PurchaseBill({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.supplierPhone,
    required this.items,
    required this.totalAmount,
    required this.paidAmount,
    this.paymentMode,
    required this.paymentType,
    required this.date,
    this.invoiceRef,
    this.notes,
  });

  double get balance => totalAmount - paidAmount;
  bool get isFullyPaid => paidAmount >= totalAmount;
  bool get isCredit => paymentType == PurchasePaymentType.credit;

  factory PurchaseBill.fromJson(Map<String, dynamic> j) => PurchaseBill(
        id: j['id'],
        supplierId: j['supplier_id'],
        supplierName: j['supplier_name'] ?? '',
        supplierPhone: j['supplier_phone'] ?? '',
        items: (j['items'] as List?)
                ?.map((e) => PurchaseBillItem.fromJson(e))
                .toList() ??
            [],
        totalAmount: double.tryParse(j['total_amount'].toString()) ?? 0,
        paidAmount: double.tryParse(j['paid_amount'].toString()) ?? 0,
        paymentMode: j['payment_mode'] != null
            ? PaymentMode.values.firstWhere(
                (e) => e.name == j['payment_mode'],
                orElse: () => PaymentMode.cash,
              )
            : null,
        paymentType: PurchasePaymentType.values.firstWhere(
          (e) => e.name == j['payment_type'],
          orElse: () => PurchasePaymentType.full,
        ),
        date: DateTime.parse(j['date'] ?? DateTime.now().toIso8601String()),
        invoiceRef: j['invoice_ref'],
        notes: j['notes'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'supplier_phone': supplierPhone,
        'items': items.map((e) => e.toJson()).toList(),
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'payment_mode': paymentMode?.name,
        'payment_type': paymentType.name,
        'date': date.toIso8601String(),
        'invoice_ref': invoiceRef,
        'notes': notes,
      };
}

// ─── Purchase Return ──────────────────────────────────────────────────────────

class PurchaseReturn {
  final int id;
  final int purchaseBillId;
  final int supplierId;
  final String supplierName;
  final List<PurchaseBillItem> items;
  final double totalAmount;
  final PaymentMode refundMode;
  final DateTime date;
  final String? notes;

  PurchaseReturn({
    required this.id,
    required this.purchaseBillId,
    required this.supplierId,
    required this.supplierName,
    required this.items,
    required this.totalAmount,
    required this.refundMode,
    required this.date,
    this.notes,
  });

  factory PurchaseReturn.fromJson(Map<String, dynamic> j) => PurchaseReturn(
        id: j['id'],
        purchaseBillId: j['purchase_bill_id'],
        supplierId: j['supplier_id'],
        supplierName: j['supplier_name'] ?? '',
        items: (j['items'] as List?)
                ?.map((e) => PurchaseBillItem.fromJson(e))
                .toList() ??
            [],
        totalAmount: double.tryParse(j['total_amount'].toString()) ?? 0,
        refundMode: PaymentMode.values.firstWhere(
          (e) => e.name == j['refund_mode'],
          orElse: () => PaymentMode.cash,
        ),
        date: DateTime.parse(j['date'] ?? DateTime.now().toIso8601String()),
        notes: j['notes'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'purchase_bill_id': purchaseBillId,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'items': items.map((e) => e.toJson()).toList(),
        'total_amount': totalAmount,
        'refund_mode': refundMode.name,
        'date': date.toIso8601String(),
        'notes': notes,
      };
}
