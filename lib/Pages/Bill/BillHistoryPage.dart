import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../Model/BillModel.dart';
import '../../Model/CustomerModel.dart';
import '../../Model/UserModel.dart';
import '../../Provider/BillProvider.dart';
import '../../Provider/CustomerProvider.dart';
import 'BillDetailsPage.dart';
import 'BillPage.dart';
import '../Poducts/ProductListPage.dart';

class BillHistoryPage extends StatefulWidget {
  const BillHistoryPage({Key? key}) : super(key: key);

  @override
  State<BillHistoryPage> createState() => _BillHistoryPageState();
}

class _BillHistoryPageState extends State<BillHistoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BillProvider>().fetchBillHistory();
      context.read<CustomerProvider>().fetchCustomers();
    });
  }

  void _startNewBill(BuildContext context) {
    final customers = context.read<CustomerProvider>().customers;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _CustomerPickerSheet(
        customers: customers,
        onPicked: (customer) {
          Navigator.pop(context);
          final user = UserModel(
            id: customer.id.toString(),
            name: customer.name,
            phone: customer.phone,
            email: customer.email,
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductListPage(user: user),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BillProvider>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _startNewBill(context),
          icon: const Icon(Icons.add),
          label: const Text('New Bill'),
        ),
        appBar: AppBar(
          title: const Text('Bill History'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'History'),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Hold Bills'),
                    if (bp.holdCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${bp.holdCount}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _HistoryTab(bp: bp),
            _HoldTab(bp: bp),
          ],
        ),
      ),
    );
  }
}

// ─── History tab ───────────────────────────────────────────────────────────────

class _HistoryTab extends StatelessWidget {
  final BillProvider bp;
  const _HistoryTab({required this.bp});

  @override
  Widget build(BuildContext context) {
    if (bp.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (bp.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Error: ${bp.error}',
                style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => bp.fetchBillHistory(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (bp.bills.isEmpty) {
      return const Center(child: Text('No bills yet.'));
    }
    return RefreshIndicator(
      onRefresh: bp.fetchBillHistory,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: bp.bills.length,
        itemBuilder: (_, i) => _BillCard(bill: bp.bills[i]),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  final Bill bill;
  const _BillCard({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        dense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        title: Text(
          bill.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(
          '₹${bill.total.toStringAsFixed(2)}  •  ${bill.billDate}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: SizedBox(
          width: 110,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: bill.paid
                      ? Colors.green.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: bill.paid ? Colors.green : Colors.orange),
                ),
                child: Text(
                  bill.paid ? 'Paid' : 'Due',
                  style: TextStyle(
                      color: bill.paid ? Colors.green : Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.print_outlined, size: 20, color: Colors.indigo),
                tooltip: 'Print Bill',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => BillDetailsPage(billId: bill.id, autoPrint: true)),
                ),
              ),
            ],
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => BillDetailsPage(billId: bill.id)),
        ),
      ),
    );
  }
}

// ─── Held tab ──────────────────────────────────────────────────────────────────

class _HoldTab extends StatelessWidget {
  final BillProvider bp;
  const _HoldTab({required this.bp});

  @override
  Widget build(BuildContext context) {
    if (bp.holdBills.isEmpty) {
      return const Center(child: Text('No hold bills.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: bp.holdBills.length,
      itemBuilder: (_, i) => _HoldCard(
        held: bp.holdBills[i],
        onResume: () => _resume(context, bp.holdBills[i]),
        onDiscard: () => _discard(context, bp, bp.holdBills[i].invoiceNo),
      ),
    );
  }

  void _resume(BuildContext context, HoldBill held) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BillPage(
          user: _userFromHold(held),
          selectedProducts: const [],
          resumedBill: held,
        ),
      ),
    );
  }

  void _discard(BuildContext context, BillProvider bp, String invoiceNo) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard hold bill?'),
        content: Text('Invoice $invoiceNo will be removed permanently.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              bp.removeHoldBill(invoiceNo);
              Navigator.pop(ctx);
            },
            child: const Text('Discard',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// Helper to reconstruct a UserModel from HoldBill for resume
UserModel _userFromHold(HoldBill h) => UserModel(
      id: h.customerId,
      name: h.customerName,
      phone: h.customerPhone,
      email: h.customerEmail,
    );

class _HoldCard extends StatelessWidget {
  final HoldBill held;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  const _HoldCard({
    required this.held,
    required this.onResume,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(held.invoiceNo,
                      style:
                          const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(held.customerName,
                      style: const TextStyle(fontSize: 13)),
                  Text(
                    '${held.itemCount} item(s)  •  ≈₹${held.approxTotal.toStringAsFixed(2)}',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600),
                  ),
                  Text(
                    'Hold at ${_fmt(held.holdAt)}',
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                ElevatedButton(
                  onPressed: onResume,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Resume'),
                ),
                const SizedBox(height: 4),
                OutlinedButton(
                  onPressed: onDiscard,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Discard'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}  $h:$m';
  }
}

// ─── Customer picker bottom sheet ──────────────────────────────────────────────

class _CustomerPickerSheet extends StatefulWidget {
  final List<CustomerModel> customers;
  final ValueChanged<CustomerModel> onPicked;

  const _CustomerPickerSheet({required this.customers, required this.onPicked});

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.customers.where((c) {
      final q = _query.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.email.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scroll) => Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Select Customer',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search name, phone…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No customers found'))
                : ListView.builder(
                    controller: scroll,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(c.name[0].toUpperCase()),
                        ),
                        title: Text(c.name),
                        subtitle: Text(c.phone),
                        onTap: () => widget.onPicked(c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
