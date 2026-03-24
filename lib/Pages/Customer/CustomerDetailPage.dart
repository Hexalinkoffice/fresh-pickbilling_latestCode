import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/BillModel.dart';
import '../../Model/CustomerModel.dart';
import '../../Model/PaymentModel.dart';
import '../../Provider/BillProvider.dart';
import '../../Provider/PaymentProvider.dart';

// ─── Helper ───────────────────────────────────────────────────────────────────

String _fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

Color _modeColor(PaymentMode mode) {
  switch (mode) {
    case PaymentMode.cash:
      return Colors.green.shade600;
    case PaymentMode.card:
      return Colors.blue.shade600;
    case PaymentMode.upi:
      return Colors.purple.shade600;
    case PaymentMode.bankTransfer:
      return Colors.indigo.shade600;
  }
}

// ─── Page ─────────────────────────────────────────────────────────────────────

class CustomerDetailPage extends StatefulWidget {
  final CustomerModel customer;

  const CustomerDetailPage({Key? key, required this.customer})
      : super(key: key);

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<BillProvider>(context, listen: false).fetchBillHistory();
      Provider.of<PaymentProvider>(context, listen: false).fetchAll();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final billProvider = Provider.of<BillProvider>(context);
    final payProvider = Provider.of<PaymentProvider>(context);

    // Filter data for this customer
    final bills = billProvider.bills
        .where((b) => b.phoneNo == widget.customer.phone)
        .toList();

    final txns = payProvider.transactions
        .where((t) => t.customerPhone == widget.customer.phone)
        .toList();

    final creditInfo = payProvider.customerCredits.firstWhere(
      (c) => c.phone == widget.customer.phone,
      orElse: () => CustomerCredit(
        customerId: widget.customer.id,
        name: widget.customer.name,
        phone: widget.customer.phone,
        creditBalance: 0,
      ),
    );

    // Stats
    final totalBilled = bills.fold(0.0, (s, b) => s + b.total);
    final totalPaid = txns
        .where((t) => t.type == TransactionType.payment)
        .fold(0.0, (s, t) => s + t.paidAmount);
    final cashTxnCount = txns
        .where((t) =>
            t.type == TransactionType.payment &&
            t.splits.any((s) => s.mode == PaymentMode.cash))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.customer.name),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.receipt_long), text: 'Bills'),
            Tab(icon: Icon(Icons.swap_horiz), text: 'Payments'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'Credit'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Customer Header ──
          _CustomerHeader(
            customer: widget.customer,
            totalBilled: totalBilled,
            totalPaid: totalPaid,
            creditBalance: creditInfo.creditBalance,
            cashTxnCount: cashTxnCount,
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _BillsTab(bills: bills, loading: billProvider.loading),
                _PaymentsTab(txns: txns, loading: payProvider.loading),
                _CreditTab(
                  customer: widget.customer,
                  creditInfo: creditInfo,
                  txns: txns,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Customer Header ──────────────────────────────────────────────────────────

class _CustomerHeader extends StatelessWidget {
  final CustomerModel customer;
  final double totalBilled;
  final double totalPaid;
  final double creditBalance;
  final int cashTxnCount;

  const _CustomerHeader({
    required this.customer,
    required this.totalBilled,
    required this.totalPaid,
    required this.creditBalance,
    required this.cashTxnCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.teal.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Profile card ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.teal.shade300,
                  child: Text(
                    customer.name[0].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name (prominent)
                      Text(
                        customer.name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      // Email
                      if (customer.email.isNotEmpty)
                        _MetaRow(Icons.email_outlined, customer.email),
                      // Phone
                      _MetaRow(Icons.phone_outlined, customer.phone),
                      const SizedBox(height: 4),
                      // Name label (repeated as labeled field)
                      Row(
                        children: [
                          Text(
                            'Name: ',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500),
                          ),
                          Text(
                            customer.name,
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.teal.shade700,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Credit badge
                if (creditBalance != 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: creditBalance > 0
                          ? Colors.red.shade100
                          : Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: creditBalance > 0
                              ? Colors.red.shade300
                              : Colors.green.shade300),
                    ),
                    child: Column(
                      children: [
                        Text(
                          creditBalance > 0 ? 'CREDIT' : 'ADVANCE',
                          style: TextStyle(
                              color: creditBalance > 0
                                  ? Colors.red
                                  : Colors.green,
                              fontSize: 9,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '₹${creditBalance.abs().toStringAsFixed(0)}',
                          style: TextStyle(
                              color: creditBalance > 0
                                  ? Colors.red
                                  : Colors.green,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ── Stats row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                    child: _StatCard(
                        'Total Billed',
                        '₹${totalBilled.toStringAsFixed(0)}',
                        Colors.blue)),
                const SizedBox(width: 6),
                Expanded(
                    child: _StatCard(
                        'Total Paid',
                        '₹${totalPaid.toStringAsFixed(0)}',
                        Colors.green)),
                const SizedBox(width: 6),
                Expanded(
                    child: _StatCard(
                        'Cash Txns', '$cashTxnCount', Colors.orange)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 13, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(text,
              style:
                  TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w500)),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      );
}

// ─── Tab 1: Bills ─────────────────────────────────────────────────────────────

class _BillsTab extends StatelessWidget {
  final List<Bill> bills;
  final bool loading;

  const _BillsTab({required this.bills, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (bills.isEmpty) {
      return const Center(child: Text('No bills for this customer'));
    }

    final totalBilled = bills.fold(0.0, (s, b) => s + b.total);
    final paidCount = bills.where((b) => b.paid).length;

    return Column(
      children: [
        // Mini summary
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _PillStat('${bills.length} Bills', Colors.blue),
              const SizedBox(width: 8),
              _PillStat('$paidCount Paid', Colors.green),
              const SizedBox(width: 8),
              _PillStat(
                  '${bills.length - paidCount} Pending', Colors.orange),
              const Spacer(),
              Text('₹${totalBilled.toStringAsFixed(0)} total',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: bills.length,
            itemBuilder: (ctx, i) {
              final b = bills[i];
              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: b.paid
                        ? Colors.green.shade100
                        : Colors.orange.shade100,
                    child: Icon(
                        b.paid ? Icons.check_circle : Icons.pending,
                        color: b.paid ? Colors.green : Colors.orange,
                        size: 20),
                  ),
                  title: Text('₹${b.total.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Bill #${b.id}  •  ${b.billDate}'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: b.paid ? Colors.green : Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(b.paid ? 'Paid' : 'Pending',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 11)),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PillStat extends StatelessWidget {
  final String label;
  final Color color;
  const _PillStat(this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.4))),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      );
}

// ─── Tab 2: Payments ──────────────────────────────────────────────────────────

class _PaymentsTab extends StatelessWidget {
  final List<PaymentTransaction> txns;
  final bool loading;

  const _PaymentsTab({required this.txns, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (txns.isEmpty) {
      return const Center(child: Text('No payment records'));
    }

    final cashTotal = txns
        .where((t) =>
            t.type == TransactionType.payment &&
            t.splits.any((s) => s.mode == PaymentMode.cash))
        .fold(0.0, (s, t) => s + t.paidAmount);
    final creditTotal = txns
        .where((t) =>
            t.type == TransactionType.payment &&
            !t.splits.any((s) => s.mode == PaymentMode.cash))
        .fold(0.0, (s, t) => s + t.paidAmount);

    return Column(
      children: [
        // Cash vs Credit summary
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: _ModeBreakdown(
                  label: 'Cash Total',
                  icon: Icons.money,
                  amount: cashTotal,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeBreakdown(
                  label: 'Card / UPI / Bank',
                  icon: Icons.credit_card,
                  amount: creditTotal,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: txns.length,
            itemBuilder: (ctx, i) {
              final t = txns[i];
              final isRefund = t.type == TransactionType.refund;
              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: isRefund
                            ? Colors.orange.shade100
                            : Colors.teal.shade100,
                        child: Icon(
                            isRefund ? Icons.undo : Icons.payment,
                            color: isRefund
                                ? Colors.orange
                                : Colors.teal,
                            size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                    '₹${t.paidAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                                const SizedBox(width: 8),
                                // Mode chips
                                ...t.splits.map((s) => Container(
                                      margin: const EdgeInsets.only(
                                          right: 4),
                                      padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _modeColor(s.mode),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Text(s.mode.label,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9)),
                                    )),
                              ],
                            ),
                            Text(_fmtDate(t.date),
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                            if (t.notes != null)
                              Text(t.notes!,
                                  style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                      Text(
                        isRefund ? 'Refund' : 'Paid',
                        style: TextStyle(
                            color:
                                isRefund ? Colors.orange : Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModeBreakdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final double amount;
  final Color color;

  const _ModeBreakdown(
      {required this.label,
      required this.icon,
      required this.amount,
      required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
                Text('₹${amount.toStringAsFixed(2)}',
                    style: TextStyle(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      );
}

// ─── Tab 3: Credit ────────────────────────────────────────────────────────────

class _CreditTab extends StatelessWidget {
  final CustomerModel customer;
  final CustomerCredit creditInfo;
  final List<PaymentTransaction> txns;

  const _CreditTab({
    required this.customer,
    required this.creditInfo,
    required this.txns,
  });

  @override
  Widget build(BuildContext context) {
    final balance = creditInfo.creditBalance;
    final owes = balance > 0;
    final isAdvance = balance < 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Balance Card ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: owes
                    ? [Colors.red.shade700, Colors.red.shade400]
                    : isAdvance
                        ? [Colors.green.shade700, Colors.green.shade400]
                        : [Colors.grey.shade600, Colors.grey.shade400],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      owes
                          ? Icons.arrow_upward
                          : isAdvance
                              ? Icons.arrow_downward
                              : Icons.check_circle,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      owes
                          ? 'Outstanding Balance'
                          : isAdvance
                              ? 'Advance Paid'
                              : 'Account Settled',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '₹${balance.abs().toStringAsFixed(2)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold),
                ),
                Text(
                  owes
                      ? '${customer.name} owes you this amount'
                      : isAdvance
                          ? '${customer.name} has paid in advance'
                          : 'All transactions are settled',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Cash vs Credit breakdown ──
          Row(
            children: [
              Expanded(
                child: _BreakdownCard(
                  label: 'Cash Payments',
                  icon: Icons.money,
                  color: Colors.green,
                  txns: txns
                      .where((t) =>
                          t.type == TransactionType.payment &&
                          t.splits.any((s) => s.mode == PaymentMode.cash))
                      .toList(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BreakdownCard(
                  label: 'Credit/Digital',
                  icon: Icons.credit_card,
                  color: Colors.blue,
                  txns: txns
                      .where((t) =>
                          t.type == TransactionType.payment &&
                          !t.splits.any((s) => s.mode == PaymentMode.cash))
                      .toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Record Payment Button ──
          if (owes)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) =>
                      _RecordCreditPaymentDialog(customer: customer),
                ),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Record Credit Payment',
                    style:
                        TextStyle(color: Colors.white, fontSize: 15)),
              ),
            ),
          const SizedBox(height: 20),

          // ── Recent Activity ──
          const Text('Recent Activity',
              style:
                  TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (txns.isEmpty)
            const Text('No transactions',
                style: TextStyle(color: Colors.grey))
          else
            ...txns.take(6).map((t) {
              final isRefund = t.type == TransactionType.refund;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  isRefund ? Icons.undo : Icons.arrow_downward,
                  color: isRefund ? Colors.orange : Colors.green,
                  size: 20,
                ),
                title: Text('₹${t.paidAmount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(_fmtDate(t.date)),
                trailing: Wrap(
                  spacing: 4,
                  children: t.splits
                      .map((s) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _modeColor(s.mode),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(s.mode.label,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9)),
                          ))
                      .toList(),
                ),
              );
            }).toList(),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final List<PaymentTransaction> txns;

  const _BreakdownCard(
      {required this.label,
      required this.icon,
      required this.color,
      required this.txns});

  @override
  Widget build(BuildContext context) {
    final total = txns.fold(0.0, (s, t) => s + t.paidAmount);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
          Text('${txns.length} transactions',
              style:
                  TextStyle(color: color.withOpacity(0.7), fontSize: 11)),
          Text('₹${total.toStringAsFixed(2)}',
              style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ─── Record Credit Payment Dialog ────────────────────────────────────────────

class _RecordCreditPaymentDialog extends StatefulWidget {
  final CustomerModel customer;
  const _RecordCreditPaymentDialog({required this.customer});

  @override
  State<_RecordCreditPaymentDialog> createState() =>
      _RecordCreditPaymentDialogState();
}

class _RecordCreditPaymentDialogState
    extends State<_RecordCreditPaymentDialog> {
  final _amtCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  PaymentMode _mode = PaymentMode.cash;
  bool _loading = false;

  @override
  void dispose() {
    _amtCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Payment from ${widget.customer.name}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _amtCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.currency_rupee)),
            ),
            const SizedBox(height: 12),
            const Text('Payment Mode:',
                style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: PaymentMode.values.map((mode) {
                final sel = _mode == mode;
                return ChoiceChip(
                  label: Text(mode.label),
                  selected: sel,
                  selectedColor: Colors.teal,
                  labelStyle:
                      TextStyle(color: sel ? Colors.white : null),
                  onSelected: (_) => setState(() => _mode = mode),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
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
                  final amt = double.tryParse(_amtCtrl.text);
                  if (amt == null || amt <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Enter a valid amount')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok =
                      await Provider.of<PaymentProvider>(context,
                              listen: false)
                          .recordPayment(
                    customerName: widget.customer.name,
                    customerPhone: widget.customer.phone,
                    totalAmount: amt,
                    splits: [PaymentSplit(mode: _mode, amount: amt)],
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
                            : 'Failed to record')));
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
