enum PaymentMode { cash, card, upi, bankTransfer }

extension PaymentModeExt on PaymentMode {
  String get label {
    switch (this) {
      case PaymentMode.cash:
        return 'Cash';
      case PaymentMode.card:
        return 'Card';
      case PaymentMode.upi:
        return 'UPI';
      case PaymentMode.bankTransfer:
        return 'Bank Transfer';
    }
  }
}

class PaymentSplit {
  final PaymentMode mode;
  final double amount;

  PaymentSplit({required this.mode, required this.amount});

  Map<String, dynamic> toJson() => {'mode': mode.name, 'amount': amount};

  factory PaymentSplit.fromJson(Map<String, dynamic> j) => PaymentSplit(
        mode: PaymentMode.values.firstWhere(
          (e) => e.name == j['mode'],
          orElse: () => PaymentMode.cash,
        ),
        amount: double.tryParse(j['amount'].toString()) ?? 0,
      );
}

enum TransactionType { payment, refund }

enum PaymentStatus { pending, completed, failed }

class PaymentTransaction {
  final int id;
  final int? billId;
  final String customerName;
  final String customerPhone;
  final double totalAmount;
  final double paidAmount;
  final List<PaymentSplit> splits;
  final TransactionType type;
  final PaymentStatus status;
  final DateTime date;
  final String? notes;

  PaymentTransaction({
    required this.id,
    this.billId,
    required this.customerName,
    required this.customerPhone,
    required this.totalAmount,
    required this.paidAmount,
    required this.splits,
    required this.type,
    required this.status,
    required this.date,
    this.notes,
  });

  double get balance => totalAmount - paidAmount;
  bool get isFullyPaid => paidAmount >= totalAmount;

  factory PaymentTransaction.fromJson(Map<String, dynamic> j) =>
      PaymentTransaction(
        id: j['id'],
        billId: j['bill_id'],
        customerName: j['customer_name'] ?? '',
        customerPhone: j['customer_phone'] ?? '',
        totalAmount: double.tryParse(j['total_amount'].toString()) ?? 0,
        paidAmount: double.tryParse(j['paid_amount'].toString()) ?? 0,
        splits: (j['splits'] as List?)
                ?.map((e) => PaymentSplit.fromJson(e))
                .toList() ??
            [],
        type: TransactionType.values.firstWhere(
          (e) => e.name == j['type'],
          orElse: () => TransactionType.payment,
        ),
        status: PaymentStatus.values.firstWhere(
          (e) => e.name == j['status'],
          orElse: () => PaymentStatus.completed,
        ),
        date: DateTime.parse(j['date'] ?? DateTime.now().toIso8601String()),
        notes: j['notes'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bill_id': billId,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'splits': splits.map((e) => e.toJson()).toList(),
        'type': type.name,
        'status': status.name,
        'date': date.toIso8601String(),
        'notes': notes,
      };
}

class CustomerCredit {
  final int customerId;
  final String name;
  final String phone;
  // positive = customer owes us, negative = advance paid by customer
  final double creditBalance;
  final DateTime? lastTransaction;

  CustomerCredit({
    required this.customerId,
    required this.name,
    required this.phone,
    required this.creditBalance,
    this.lastTransaction,
  });

  factory CustomerCredit.fromJson(Map<String, dynamic> j) => CustomerCredit(
        customerId: j['customer_id'],
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        creditBalance: double.tryParse(j['credit_balance'].toString()) ?? 0,
        lastTransaction: j['last_transaction'] != null
            ? DateTime.parse(j['last_transaction'])
            : null,
      );
}

class SupplierPayment {
  final int id;
  final int supplierId;
  final String supplierName;
  final String supplierPhone;
  final double amount;
  final PaymentMode mode;
  final PaymentStatus status;
  final DateTime date;
  final String? invoiceRef;
  final String? notes;

  SupplierPayment({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.supplierPhone,
    required this.amount,
    required this.mode,
    required this.status,
    required this.date,
    this.invoiceRef,
    this.notes,
  });

  factory SupplierPayment.fromJson(Map<String, dynamic> j) => SupplierPayment(
        id: j['id'],
        supplierId: j['supplier_id'],
        supplierName: j['supplier_name'] ?? '',
        supplierPhone: j['supplier_phone'] ?? '',
        amount: double.tryParse(j['amount'].toString()) ?? 0,
        mode: PaymentMode.values.firstWhere(
          (e) => e.name == j['mode'],
          orElse: () => PaymentMode.cash,
        ),
        status: PaymentStatus.values.firstWhere(
          (e) => e.name == j['status'],
          orElse: () => PaymentStatus.completed,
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
        'amount': amount,
        'mode': mode.name,
        'status': status.name,
        'date': date.toIso8601String(),
        'invoice_ref': invoiceRef,
        'notes': notes,
      };
}
