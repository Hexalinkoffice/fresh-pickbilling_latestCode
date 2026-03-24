/// Order status from Shopping app - used for accept/reject in Billing app.
enum OrderStatus { pending, accepted, rejected }

extension OrderStatusX on OrderStatus {
  String get value {
    switch (this) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.accepted:
        return 'accepted';
      case OrderStatus.rejected:
        return 'rejected';
    }
  }
}

OrderStatus _orderStatusFromString(String? s) {
  if (s == null) return OrderStatus.pending;
  switch (s.toLowerCase()) {
    case 'accepted':
      return OrderStatus.accepted;
    case 'rejected':
      return OrderStatus.rejected;
    default:
      return OrderStatus.pending;
  }
}

/// Summary of a shopping order (for list screen).
class ShoppingOrder {
  final int id;
  final String? customerName;
  final String? customerPhone;
  final String? orderDate;
  final double total;
  final OrderStatus status;

  ShoppingOrder({
    required this.id,
    this.customerName,
    this.customerPhone,
    this.orderDate,
    required this.total,
    this.status = OrderStatus.pending,
  });

  factory ShoppingOrder.fromJson(Map<String, dynamic> json) {
    return ShoppingOrder(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      customerName: json['customer_name'] ?? json['customerName'] ?? json['name'],
      customerPhone: json['customer_phone'] ?? json['customerPhone'] ?? json['phone_no'] ?? json['phone'],
      orderDate: json['order_date'] ?? json['orderDate'] ?? json['created_at']?.toString(),
      total: (json['total'] is num) ? (json['total'] as num).toDouble() : double.tryParse(json['total'].toString()) ?? 0.0,
      status: _orderStatusFromString(json['status']?.toString()),
    );
  }

  bool get isPending => status == OrderStatus.pending;
}

/// Full order details with line items (for detail screen).
class ShoppingOrderDetail {
  final int id;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? orderDate;
  final double total;
  final OrderStatus status;
  final List<OrderItem> items;

  ShoppingOrderDetail({
    required this.id,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.orderDate,
    required this.total,
    this.status = OrderStatus.pending,
    this.items = const [],
  });

  factory ShoppingOrderDetail.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    final itemsJson = data['items'] ?? data['order_items'] ?? data['details'] ?? [];
    return ShoppingOrderDetail(
      id: data['id'] is int ? data['id'] : int.tryParse(data['id'].toString()) ?? 0,
      customerName: data['customer_name'] ?? data['customerName'] ?? data['name'],
      customerPhone: data['customer_phone'] ?? data['customerPhone'] ?? data['phone_no'] ?? data['phone'],
      customerEmail: data['customer_email'] ?? data['email'] ?? data['email_id'],
      orderDate: data['order_date'] ?? data['orderDate'] ?? data['created_at']?.toString(),
      total: (data['total'] is num) ? (data['total'] as num).toDouble() : double.tryParse(data['total'].toString()) ?? 0.0,
      status: _orderStatusFromString(data['status']?.toString()),
      items: (itemsJson as List<dynamic>).map((e) => OrderItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  bool get isPending => status == OrderStatus.pending;
}

class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final double price;

  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    final name = product is Map
        ? (product['name'] ?? product['product_name'] ?? '')
        : (json['product_name'] ?? json['name'] ?? '');
    return OrderItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      productId: json['product_id'] is int ? json['product_id'] : int.tryParse(json['product_id'].toString()) ?? 0,
      productName: name is String ? name : name.toString(),
      quantity: json['quantity'] is int ? json['quantity'] : int.tryParse(json['quantity'].toString()) ?? 0,
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : double.tryParse(json['price'].toString()) ?? 0.0,
    );
  }
}
