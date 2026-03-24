import 'package:flutter/material.dart';
import '../../Model/OrderModel.dart';
import '../../Services/ApiServices.dart';

/// Shows a single shopping order and allows Accept / Reject (when status is pending).
class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({Key? key, required this.orderId}) : super(key: key);

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Future<ShoppingOrderDetail> _orderFuture;
  OrderStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    _orderFuture = ApiService.fetchOrderDetails(widget.orderId);
  }

  Future<void> _acceptOrder() async {
    try {
      final success = await ApiService.acceptOrder(widget.orderId);
      if (success && mounted) {
        setState(() {
          _currentStatus = OrderStatus.accepted;
          _orderFuture = ApiService.fetchOrderDetails(widget.orderId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Order accepted"),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to accept order")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  Future<void> _rejectOrder() async {
    try {
      final success = await ApiService.rejectOrder(widget.orderId);
      if (success && mounted) {
        setState(() {
          _currentStatus = OrderStatus.rejected;
          _orderFuture = ApiService.fetchOrderDetails(widget.orderId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Order rejected"),
            backgroundColor: Colors.red,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to reject order")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Order #${widget.orderId}")),
      body: FutureBuilder<ShoppingOrderDetail>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Error: ${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final order = snapshot.data!;
          final status = _currentStatus ?? order.status;
          final canAcceptReject = status == OrderStatus.pending;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    "SHOPPING ORDER",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(thickness: 2),

                Text(
                  "Order No: #${order.id}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (order.orderDate != null) Text("Date: ${order.orderDate}"),
                Text(
                  "Status: ${status.value.toUpperCase()}",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: status == OrderStatus.pending
                        ? Colors.orange
                        : status == OrderStatus.accepted
                            ? Colors.green
                            : Colors.red,
                  ),
                ),
                const SizedBox(height: 12),

                if (canAcceptReject) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _acceptOrder,
                          icon: const Icon(Icons.check_circle),
                          label: const Text("Accept"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _rejectOrder,
                          icon: const Icon(Icons.cancel),
                          label: const Text("Reject"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                const Text(
                  "Customer:",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                if (order.customerName != null) Text(order.customerName!),
                if (order.customerPhone != null) Text(order.customerPhone!),
                if (order.customerEmail != null) Text(order.customerEmail!),
                const Divider(thickness: 2),
                const SizedBox(height: 8),

                Container(
                  color: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  child: const Row(
                    children: [
                      Expanded(flex: 4, child: Text("Product")),
                      Expanded(flex: 2, child: Text("Qty", textAlign: TextAlign.center)),
                      Expanded(flex: 3, child: Text("Price", textAlign: TextAlign.right)),
                    ],
                  ),
                ),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                    child: Row(
                      children: [
                        Expanded(flex: 4, child: Text(item.productName)),
                        Expanded(
                          flex: 2,
                          child: Text("${item.quantity}", textAlign: TextAlign.center),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            "₹${item.price.toStringAsFixed(2)}",
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(thickness: 2),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "Total: ₹${order.total.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
