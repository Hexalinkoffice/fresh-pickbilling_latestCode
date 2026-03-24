import 'ProductModel.dart';

class BillDetailsResponse {
  final BillDetails bill;
  final String message;

  BillDetailsResponse({
    required this.bill,
    required this.message,
  });

  factory BillDetailsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return BillDetailsResponse(
      bill: BillDetails.fromJson(data),
      message: json['message'] ?? '',
    );
  }
}

class BillDetails {
  final int id;
  final String name;
  final String phoneNo;
  final String? emailId;
  final String billDate;
  final double total;
  final int branchId;
  final bool paid;
  final List<BillDetailItem> details;

  BillDetails({
    required this.id,
    required this.name,
    this.emailId,
    required this.phoneNo,
    required this.billDate,
    required this.total,
    required this.branchId,
    required this.paid,
    required this.details,
  });

  factory BillDetails.fromJson(Map<String, dynamic> json) {
    return BillDetails(
      id: json['id'],
      name: json['name'],
      emailId: json['email_id'],
      phoneNo: json['phone_no'],
      billDate: json['bill_date'],
      total: double.tryParse(json['total'].toString()) ?? 0.0,
      branchId: json['branch_id'],
      paid: json['paid'] ?? false,
      details: (json['details'] as List<dynamic>?)
          ?.map((e) => BillDetailItem.fromJson(e))
          .toList() ??
          [],
    );
  }
}

class BillDetailItem {
  final int id;
  final int billId;
  final int productId;
  final int quantity;
  final double price;
  final Product product;

  BillDetailItem({
    required this.id,
    required this.billId,
    required this.productId,
    required this.quantity,
    required this.price,
    required this.product,
  });

  factory BillDetailItem.fromJson(Map<String, dynamic> json) {
    return BillDetailItem(
      id: json['id'],
      billId: json['bill_id'],
      productId: json['product_id'],
      quantity: json['quantity'],
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      product: Product.fromJson(json['product']),
    );
  }
}
