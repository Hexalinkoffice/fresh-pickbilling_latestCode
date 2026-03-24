import 'package:flutter/material.dart';
import '../../Model/BillDerailsModel.dart';
import '../../Services/ApiServices.dart';

class BillDetailsPage extends StatefulWidget {
  final int billId;

  const BillDetailsPage({Key? key, required this.billId}) : super(key: key);

  @override
  State<BillDetailsPage> createState() => _BillDetailsPageState();
}

class _BillDetailsPageState extends State<BillDetailsPage> {
  late Future<BillDetailsResponse> _billFuture;
  bool? isPaid;

  @override
  void initState() {
    super.initState();
    _billFuture = ApiService.fetchBillDetails(widget.billId);
  }

  void _updatePaymentStatus(int billId, bool paid) async {
    try {
      final success = await ApiService.updatePaymentStatus(
        billId,
        paid ? 1 : 0,
      );
      if (success) {
        setState(() {
          isPaid = paid;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Payment status updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update payment status.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bill Details")),
      body: FutureBuilder<BillDetailsResponse>(
        future: _billFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final bill = snapshot.data!.bill;

          if (isPaid == null) {
            isPaid = bill.paid; // assuming `bill.paid` is a bool
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Center(
                  child: Text(
                    "FRESH AND PICKS",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    "Invoice",
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade700),
                  ),
                ),
                const Divider(thickness: 2),

                // Bill Info
                Text(
                  "Invoice No: INV-${bill.id}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text("Date: ${bill.billDate}"),
                Text("Branch: ${bill.branchId}"),

                const SizedBox(height: 12),

                // Payment Status Toggle
                Row(
                  children: [
                    const Text("Payment Status: "),
                    Switch(
                      value: isPaid!,
                      onChanged: (val) {
                        _updatePaymentStatus(bill.id, val);
                      },
                    ),
                    Text(isPaid! ? "Paid ✅" : "Not Paid ❌"),
                  ],
                ),

                const Divider(thickness: 2),
                const SizedBox(height: 16),

                // Customer Info
                Text(
                  "Billed To:",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(bill.name),
                Text(bill.phoneNo),
                const Divider(thickness: 2),

                // Product Table
                Container(
                  color: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 6,
                  ),
                  child: Row(
                    children: const [
                      Expanded(flex: 4, child: Text("Product")),
                      Expanded(
                        flex: 2,
                        child: Text("Qty", textAlign: TextAlign.center),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text("Price", textAlign: TextAlign.right),
                      ),
                    ],
                  ),
                ),

                ...bill.details.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 4, child: Text(item.product.name)),
                        Expanded(
                          flex: 2,
                          child: Text(
                            "${item.quantity}",
                            textAlign: TextAlign.center,
                          ),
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
                    "Total: ₹${bill.total}",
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
