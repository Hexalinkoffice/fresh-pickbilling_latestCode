import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/CustomerModel.dart';
import '../../Model/PaymentModel.dart';
import '../../Provider/CustomerProvider.dart';
import '../../Provider/PaymentProvider.dart';

// ─── Helpers ────────────────────────────────────────────────────────────────

IconData _modeIcon(PaymentMode mode) {
  switch (mode) {
    case PaymentMode.cash:
      return Icons.money;
    case PaymentMode.card:
      return Icons.credit_card;
    case PaymentMode.upi:
      return Icons.phone_android;
    case PaymentMode.bankTransfer:
      return Icons.account_balance;
  }
}

Color _statusColor(PaymentStatus s) {
  switch (s) {
    case PaymentStatus.completed:
      return Colors.green;
    case PaymentStatus.pending:
      return Colors.orange;
    case PaymentStatus.failed:
      return Colors.red;
  }
}

String _fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

// ─── Main Page ───────────────────────────────────────────────────────────────

class PaymentCreditsPage extends StatefulWidget {
  const PaymentCreditsPage({Key? key}) : super(key: key);

  @override
  State<PaymentCreditsPage> createState() => _PaymentCreditsPageState();
}

class _PaymentCreditsPageState extends State<PaymentCreditsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PaymentProvider>(context, listen: false).fetchAll();
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment & Credits'),
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.payment), text: 'Pay'),
            Tab(icon: Icon(Icons.history), text: 'History'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'Credits'),
            Tab(icon: Icon(Icons.local_shipping), text: 'Suppliers'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _MakePaymentTab(),
          _HistoryTab(),
          _CreditsTab(),
          _SuppliersTab(),
        ],
      ),
    );
  }
}

// ─── Tab 1: Make Payment ─────────────────────────────────────────────────────

class _MakePaymentTab extends StatefulWidget {
  const _MakePaymentTab({Key? key}) : super(key: key);

  @override
  State<_MakePaymentTab> createState() => _MakePaymentTabState();
}

class _MakePaymentTabState extends State<_MakePaymentTab> {
  final _formKey = GlobalKey<FormState>();
  CustomerModel? _selectedCustomer;
  final _billIdCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _splitEnabled = false;
  final List<_SplitEntry> _splits = [_SplitEntry()];
  bool _loading = false;

  @override
  void dispose() {
    _billIdCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    for (final s in _splits) {
      s.ctrl.dispose();
    }
    super.dispose();
  }

  double get _totalSplit =>
      _splits.fold(0, (s, e) => s + (double.tryParse(e.ctrl.text) ?? 0));
  double get _totalAmount => double.tryParse(_amountCtrl.text) ?? 0;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null) {
      _snack('Please select a customer');
      return;
    }

    List<PaymentSplit> splits;
    if (_splitEnabled) {
      if ((_totalSplit - _totalAmount).abs() > 0.01) {
        _snack('Split amounts must equal total (₹${_totalAmount.toStringAsFixed(2)})');
        return;
      }
      splits = _splits
          .map((e) => PaymentSplit(
              mode: e.mode, amount: double.tryParse(e.ctrl.text) ?? 0))
          .toList();
    } else {
      splits = [PaymentSplit(mode: _splits[0].mode, amount: _totalAmount)];
    }

    setState(() => _loading = true);
    final ok =
        await Provider.of<PaymentProvider>(context, listen: false).recordPayment(
      customerName: _selectedCustomer!.name,
      customerPhone: _selectedCustomer!.phone,
      totalAmount: _totalAmount,
      splits: splits,
      billId: int.tryParse(_billIdCtrl.text),
      notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
    );
    setState(() => _loading = false);

    if (ok) {
      _snack('Payment recorded successfully');
      _reset();
    } else {
      _snack('Failed to record payment');
    }
  }

  void _reset() {
    setState(() {
      _selectedCustomer = null;
      _billIdCtrl.clear();
      _amountCtrl.clear();
      _notesCtrl.clear();
      _splitEnabled = false;
      _splits
        ..clear()
        ..add(_SplitEntry());
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final customers = Provider.of<CustomerProvider>(context).customers;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Customer + Bill ID + Amount in one row ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Customer (takes most space)
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<CustomerModel>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Customer',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    value: _selectedCustomer,
                    items: customers
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                '${c.name} (${c.phone})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (c) => setState(() => _selectedCustomer = c),
                    validator: (v) => v == null ? 'Select a customer' : null,
                  ),
                ),
                const SizedBox(width: 12),
                // Bill ID
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _billIdCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Bill ID (optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.receipt),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Total Amount
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Total Amount (₹)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter amount';
                      if ((double.tryParse(v) ?? 0) <= 0)
                        return 'Enter a valid amount';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Split Toggle ──
            Row(
              children: [
                const Text('Split Payment',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const Spacer(),
                Switch(
                  value: _splitEnabled,
                  onChanged: (v) => setState(() {
                    _splitEnabled = v;
                    if (!v) {
                      _splits
                        ..clear()
                        ..add(_SplitEntry());
                    }
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ── Payment Mode / Splits ──
            if (!_splitEnabled)
              _PaymentModeSelector(
                selected: _splits[0].mode,
                onChanged: (m) => setState(() => _splits[0].mode = m),
              )
            else ...[
              ..._splits.asMap().entries.map((entry) {
                final i = entry.key;
                final s = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('Split ${i + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            const Spacer(),
                            if (_splits.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red),
                                onPressed: () =>
                                    setState(() => _splits.removeAt(i)),
                              ),
                          ],
                        ),
                        _PaymentModeSelector(
                          selected: s.mode,
                          onChanged: (m) => setState(() => s.mode = m),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: s.ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Amount (₹)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.currency_rupee),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ₹${_totalSplit.toStringAsFixed(2)} / ₹${_totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: (_totalSplit - _totalAmount).abs() < 0.01
                          ? Colors.green
                          : Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _splits.add(_SplitEntry())),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Split'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // ── Notes + Submit in one row ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _notesCtrl,
                    maxLines: 1,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.note),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Record Payment'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SplitEntry {
  PaymentMode mode;
  final TextEditingController ctrl;
  _SplitEntry({this.mode = PaymentMode.cash})
      : ctrl = TextEditingController();
}

class _PaymentModeSelector extends StatelessWidget {
  final PaymentMode selected;
  final ValueChanged<PaymentMode> onChanged;

  const _PaymentModeSelector(
      {required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: PaymentMode.values.map((mode) {
        final isSelected = selected == mode;
        return ChoiceChip(
          avatar: Icon(_modeIcon(mode),
              size: 18, color: isSelected ? Colors.white : null),
          label: Text(mode.label),
          selected: isSelected,
          selectedColor: Theme.of(context).primaryColor,
          labelStyle: TextStyle(color: isSelected ? Colors.white : null),
          onSelected: (_) => onChanged(mode),
        );
      }).toList(),
    );
  }
}

// ─── Tab 2: History ───────────────────────────────────────────────────────────

class _HistoryTab extends StatefulWidget {
  const _HistoryTab({Key? key}) : super(key: key);

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  int _filter = 0; // 0=All, 1=Payments, 2=Refunds

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PaymentProvider>(context);
    final txns = _filter == 0
        ? provider.transactions
        : _filter == 1
            ? provider.payments
            : provider.refunds;

    return Column(
      children: [
        // Filter chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              for (final e in {0: 'All', 1: 'Payments', 2: 'Refunds'}.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(e.value),
                    selected: _filter == e.key,
                    onSelected: (_) => setState(() => _filter = e.key),
                  ),
                ),
              const Spacer(),
              Text('${txns.length} records',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: provider.loading
              ? const Center(child: CircularProgressIndicator())
              : txns.isEmpty
                  ? const Center(child: Text('No transactions found'))
                  : ListView.builder(
                      itemCount: txns.length,
                      itemBuilder: (ctx, i) => _TransactionTile(
                        txn: txns[i],
                        onRefund: () => _showRefundDialog(ctx, txns[i]),
                      ),
                    ),
        ),
      ],
    );
  }

  void _showRefundDialog(BuildContext context, PaymentTransaction txn) {
    showDialog(
      context: context,
      builder: (_) => _RefundDialog(original: txn),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final PaymentTransaction txn;
  final VoidCallback onRefund;

  const _TransactionTile({required this.txn, required this.onRefund});

  @override
  Widget build(BuildContext context) {
    final isRefund = txn.type == TransactionType.refund;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Expanded(
                  child: Text(txn.customerName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                _Badge(
                    label: isRefund ? 'Refund' : 'Payment',
                    color: isRefund ? Colors.orange : Colors.blue),
                const SizedBox(width: 6),
                _Badge(
                    label: txn.status.name,
                    color: _statusColor(txn.status)),
              ],
            ),
            const SizedBox(height: 6),
            // Meta row
            Wrap(
              spacing: 12,
              children: [
                _IconText(Icons.phone, txn.customerPhone),
                _IconText(Icons.calendar_today, _fmtDate(txn.date)),
                if (txn.billId != null)
                  _IconText(Icons.receipt, 'Bill #${txn.billId}'),
              ],
            ),
            const SizedBox(height: 8),
            // Amount + splits
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('₹${txn.paidAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      if (!txn.isFullyPaid)
                        Text(
                            'Balance due: ₹${txn.balance.toStringAsFixed(2)}',
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12)),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: txn.splits
                      .map((s) => Chip(
                            avatar: Icon(_modeIcon(s.mode), size: 14),
                            label: Text('₹${s.amount.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 11)),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ))
                      .toList(),
                ),
              ],
            ),
            if (txn.notes != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(txn.notes!,
                    style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontStyle: FontStyle.italic)),
              ),
            // Refund action (only on payments)
            if (!isRefund)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRefund,
                  icon: const Icon(Icons.undo, size: 16, color: Colors.orange),
                  label: const Text('Refund',
                      style: TextStyle(color: Colors.orange)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child:
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }
}

class _IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconText(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey[600]),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }
}

// ─── Refund Dialog ────────────────────────────────────────────────────────────

class _RefundDialog extends StatefulWidget {
  final PaymentTransaction original;
  const _RefundDialog({required this.original});

  @override
  State<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<_RefundDialog> {
  final _amtCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  PaymentMode _mode = PaymentMode.cash;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _amtCtrl.text = widget.original.paidAmount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amtCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Refund — ${widget.original.customerName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Original payment: ₹${widget.original.paidAmount.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: _amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Refund Amount (₹)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            const Text('Refund via:',
                style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            _PaymentModeSelector(
                selected: _mode,
                onChanged: (m) => setState(() => _mode = m)),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                  labelText: 'Reason (optional)',
                  border: OutlineInputBorder()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading
              ? null
              : () async {
                  final amount = double.tryParse(_amtCtrl.text);
                  if (amount == null || amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Enter a valid refund amount')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok = await Provider.of<PaymentProvider>(context,
                          listen: false)
                      .recordRefund(
                    original: widget.original,
                    refundAmount: amount,
                    mode: _mode,
                    notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
                  );
                  setState(() => _loading = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content:
                            Text(ok ? 'Refund recorded' : 'Refund failed')));
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Process Refund'),
        ),
      ],
    );
  }
}

// ─── Tab 3: Credits ───────────────────────────────────────────────────────────

class _CreditsTab extends StatelessWidget {
  const _CreditsTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PaymentProvider>(context);

    if (provider.loading) return const Center(child: CircularProgressIndicator());

    final credits = provider.customerCredits;
    final totalOutstanding =
        credits.fold(0.0, (s, c) => s + (c.creditBalance > 0 ? c.creditBalance : 0));
    final totalAdvance =
        credits.fold(0.0, (s, c) => s + (c.creditBalance < 0 ? c.creditBalance.abs() : 0));

    return Column(
      children: [
        // Summary card
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade400]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Outstanding',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text('₹${totalOutstanding.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Advance Received',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text('₹${totalAdvance.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (credits.isEmpty)
          const Expanded(child: Center(child: Text('No credit records')))
        else
          Expanded(
            child: ListView.builder(
              itemCount: credits.length,
              itemBuilder: (ctx, i) {
                final c = credits[i];
                final owes = c.creditBalance > 0;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        owes ? Colors.red.shade50 : Colors.green.shade50,
                    child: Icon(
                      owes ? Icons.arrow_upward : Icons.arrow_downward,
                      color: owes ? Colors.red : Colors.green,
                    ),
                  ),
                  title: Text(c.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.phone),
                      if (c.lastTransaction != null)
                        Text('Last: ${_fmtDate(c.lastTransaction!)}',
                            style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                  isThreeLine: c.lastTransaction != null,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${c.creditBalance.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: owes ? Colors.red : Colors.green),
                      ),
                      Text(
                        owes ? 'Owes you' : 'Advance',
                        style: TextStyle(
                            fontSize: 11,
                            color: owes ? Colors.red : Colors.green),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ─── Tab 4: Suppliers ─────────────────────────────────────────────────────────

class _SuppliersTab extends StatelessWidget {
  const _SuppliersTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PaymentProvider>(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
            context: context,
            builder: (_) => const _SupplierPaymentDialog()),
        icon: const Icon(Icons.add),
        label: const Text('New Payment'),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.supplierPayments.isEmpty
              ? const Center(child: Text('No supplier payments'))
              : ListView.builder(
                  itemCount: provider.supplierPayments.length,
                  itemBuilder: (ctx, i) {
                    final sp = provider.supplierPayments[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.purple.shade50,
                          child: Icon(_modeIcon(sp.mode),
                              color: Colors.purple),
                        ),
                        title: Text(sp.supplierName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sp.supplierPhone),
                            if (sp.invoiceRef != null)
                              Text('Ref: ${sp.invoiceRef}',
                                  style: const TextStyle(fontSize: 12)),
                            Text(_fmtDate(sp.date),
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₹${sp.amount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                            _Badge(
                                label: sp.status.name,
                                color: _statusColor(sp.status)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ─── Supplier Payment Dialog ──────────────────────────────────────────────────

class _SupplierPaymentDialog extends StatefulWidget {
  const _SupplierPaymentDialog();

  @override
  State<_SupplierPaymentDialog> createState() =>
      _SupplierPaymentDialogState();
}

class _SupplierPaymentDialogState extends State<_SupplierPaymentDialog> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _amtCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  PaymentMode _mode = PaymentMode.cash;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _amtCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Supplier Payment'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Supplier Name',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Phone', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                  labelText: 'Invoice Ref (optional)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            const Align(
                alignment: Alignment.centerLeft,
                child: Text('Payment Mode:',
                    style: TextStyle(fontWeight: FontWeight.w500))),
            const SizedBox(height: 6),
            _PaymentModeSelector(
                selected: _mode,
                onChanged: (m) => setState(() => _mode = m)),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading
              ? null
              : () async {
                  if (_nameCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Supplier name is required')));
                    return;
                  }
                  final amt = double.tryParse(_amtCtrl.text);
                  if (amt == null || amt <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Enter a valid amount')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok = await Provider.of<PaymentProvider>(context,
                          listen: false)
                      .recordSupplierPayment(
                    supplierId: DateTime.now().millisecondsSinceEpoch,
                    supplierName: _nameCtrl.text,
                    supplierPhone: _phoneCtrl.text,
                    amount: amt,
                    mode: _mode,
                    invoiceRef:
                        _refCtrl.text.isEmpty ? null : _refCtrl.text,
                    notes: _notesCtrl.text.isEmpty
                        ? null
                        : _notesCtrl.text,
                  );
                  setState(() => _loading = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Payment recorded'
                            : 'Failed to record payment')));
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Record'),
        ),
      ],
    );
  }
}
