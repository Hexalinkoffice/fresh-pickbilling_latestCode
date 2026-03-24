import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/CustomerModel.dart';
import '../../Provider/CustomerProvider.dart';
import '../../Provider/PaymentProvider.dart';
import 'CustomerDetailPage.dart';

class CustomerManagementPage extends StatefulWidget {
  const CustomerManagementPage({Key? key}) : super(key: key);

  @override
  State<CustomerManagementPage> createState() =>
      _CustomerManagementPageState();
}

class _CustomerManagementPageState extends State<CustomerManagementPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
      Provider.of<PaymentProvider>(context, listen: false).fetchAll();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final custProvider = Provider.of<CustomerProvider>(context);
    final payProvider = Provider.of<PaymentProvider>(context);

    final filtered = custProvider.customers.where((c) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.name.toLowerCase().contains(q) || c.phone.contains(q);
    }).toList();

    // Build credit map: phone → creditBalance
    final creditMap = <String, double>{};
    for (final cr in payProvider.customerCredits) {
      creditMap[cr.phone] = cr.creditBalance;
    }

    final totalOutstanding = creditMap.values
        .fold(0.0, (s, v) => s + (v > 0 ? v : 0));

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
            context: context, builder: (_) => const _AddCustomerDialog()),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          // ── Summary Banner ──
          _SummaryBanner(
            totalCustomers: custProvider.customers.length,
            totalOutstanding: totalOutstanding,
          ),

          // ── Search Bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by name or phone...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() {
                              _searchCtrl.clear();
                              _query = '';
                            }))
                    : null,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),

          // ── Customer List ──
          Expanded(
            child: custProvider.loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(child: Text('No customers found'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final c = filtered[i];
                          final credit = creditMap[c.phone] ?? 0;
                          return _CustomerTile(
                            customer: c,
                            creditBalance: credit,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      CustomerDetailPage(customer: c)),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ─── Summary Banner ───────────────────────────────────────────────────────────

class _SummaryBanner extends StatelessWidget {
  final int totalCustomers;
  final double totalOutstanding;

  const _SummaryBanner(
      {required this.totalCustomers, required this.totalOutstanding});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [Colors.teal.shade700, Colors.teal.shade400]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BannerStat(
              icon: Icons.people,
              label: 'Total Customers',
              value: '$totalCustomers',
            ),
          ),
          Container(width: 1, height: 44, color: Colors.white24),
          Expanded(
            child: _BannerStat(
              icon: Icons.account_balance_wallet,
              label: 'Total Outstanding',
              value: '₹${totalOutstanding.toStringAsFixed(2)}',
              valueColor: totalOutstanding > 0
                  ? Colors.red.shade200
                  : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _BannerStat(
      {required this.icon,
      required this.label,
      required this.value,
      this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
        Text(value,
            style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// ─── Customer Tile ────────────────────────────────────────────────────────────

class _CustomerTile extends StatelessWidget {
  final CustomerModel customer;
  final double creditBalance;
  final VoidCallback onTap;

  const _CustomerTile(
      {required this.customer,
      required this.creditBalance,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasCredit = creditBalance > 0;
    final hasAdvance = creditBalance < 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: hasCredit
              ? Colors.red.shade100
              : hasAdvance
                  ? Colors.green.shade100
                  : Colors.teal.shade100,
          child: Text(
            customer.name[0].toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: hasCredit
                  ? Colors.red.shade700
                  : hasAdvance
                      ? Colors.green.shade700
                      : Colors.teal.shade700,
            ),
          ),
        ),
        title: Text(customer.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(customer.phone),
            if (customer.email.isNotEmpty)
              Text(customer.email,
                  style: const TextStyle(fontSize: 11,
                      color: Colors.grey)),
          ],
        ),
        isThreeLine: customer.email.isNotEmpty,
        trailing: hasCredit
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('₹${creditBalance.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const Text('Credit Due',
                      style: TextStyle(color: Colors.red, fontSize: 10)),
                ],
              )
            : hasAdvance
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('₹${creditBalance.abs().toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                      const Text('Advance',
                          style:
                              TextStyle(color: Colors.green, fontSize: 10)),
                    ],
                  )
                : const Icon(Icons.check_circle,
                    color: Colors.green, size: 20),
      ),
    );
  }
}

// ─── Add Customer Dialog ──────────────────────────────────────────────────────

class _AddCustomerDialog extends StatefulWidget {
  const _AddCustomerDialog();

  @override
  State<_AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<_AddCustomerDialog> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Customer'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DialogField(ctrl: _nameCtrl, label: 'Full Name *'),
          const SizedBox(height: 10),
          _DialogField(
              ctrl: _phoneCtrl,
              label: 'Phone *',
              type: TextInputType.phone),
          const SizedBox(height: 10),
          _DialogField(
              ctrl: _emailCtrl,
              label: 'Email (optional)',
              type: TextInputType.emailAddress),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading
              ? null
              : () async {
                  if (_nameCtrl.text.trim().isEmpty ||
                      _phoneCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Name and phone are required')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok = await Provider.of<CustomerProvider>(context,
                          listen: false)
                      .addCustomer(
                    name: _nameCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                    email: _emailCtrl.text.trim().isEmpty
                        ? null
                        : _emailCtrl.text.trim(),
                  );
                  setState(() => _loading = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            ok ? 'Customer added' : 'Failed to add')));
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Add'),
        ),
      ],
    );
  }
}

class _DialogField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final TextInputType type;

  const _DialogField(
      {required this.ctrl,
      required this.label,
      this.type = TextInputType.text});

  @override
  Widget build(BuildContext context) => TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      );
}
