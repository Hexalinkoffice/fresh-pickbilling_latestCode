import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/PaymentModel.dart';
import '../../Model/ProductModel.dart';
import '../../Model/PurchaseModel.dart';
import '../../Model/SupplierModel.dart';
import '../../Provider/ProductProvider.dart';
import '../../Provider/PurchaseProvider.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

IconData _modeIcon(PaymentMode m) {
  switch (m) {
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

String _fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

// ─── Main Page ────────────────────────────────────────────────────────────────

class PurchasePage extends StatefulWidget {
  const PurchasePage({Key? key}) : super(key: key);

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PurchaseProvider>(context, listen: false).fetchAll();
      Provider.of<ProductsProvider>(context, listen: false).fetchProducts();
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
        title: const Text('Purchase'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.people_alt), text: 'Suppliers'),
            Tab(icon: Icon(Icons.add_shopping_cart), text: 'New Purchase'),
            Tab(icon: Icon(Icons.history), text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _SuppliersTab(),
          _NewPurchaseTab(),
          _HistoryTab(),
        ],
      ),
    );
  }
}

// ─── Tab 1: Suppliers ─────────────────────────────────────────────────────────

class _SuppliersTab extends StatelessWidget {
  const _SuppliersTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PurchaseProvider>(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            showDialog(context: context, builder: (_) => const _AddSupplierDialog()),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Supplier'),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Credit summary banner
                if (provider.totalSupplierCredit > 0)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Colors.deepPurple.shade700,
                        Colors.deepPurple.shade400
                      ]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_wallet,
                            color: Colors.white70),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Credit Owed to Suppliers',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            Text(
                              '₹${provider.totalSupplierCredit.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: provider.suppliers.isEmpty
                      ? const Center(child: Text('No suppliers yet'))
                      : ListView.builder(
                          itemCount: provider.suppliers.length,
                          itemBuilder: (ctx, i) {
                            final s = provider.suppliers[i];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      Colors.deepPurple.shade50,
                                  child: Text(
                                    s.name[0].toUpperCase(),
                                    style: TextStyle(
                                        color: Colors.deepPurple.shade700,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(s.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                subtitle: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(s.phone),
                                    if (s.email != null)
                                      Text(s.email!,
                                          style: const TextStyle(
                                              fontSize: 12)),
                                    if (s.address != null)
                                      Text(s.address!,
                                          style: const TextStyle(
                                              fontSize: 12)),
                                  ],
                                ),
                                isThreeLine: s.address != null,
                                trailing: s.credit > 0
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '₹${s.credit.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.red),
                                          ),
                                          const Text('Credit Due',
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.red)),
                                        ],
                                      )
                                    : const Icon(Icons.check_circle,
                                        color: Colors.green),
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

// ─── Add Supplier Dialog ──────────────────────────────────────────────────────

class _AddSupplierDialog extends StatefulWidget {
  const _AddSupplierDialog();

  @override
  State<_AddSupplierDialog> createState() => _AddSupplierDialogState();
}

class _AddSupplierDialogState extends State<_AddSupplierDialog> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _creditCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _creditCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Supplier'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Field(ctrl: _nameCtrl, label: 'Name *'),
            const SizedBox(height: 10),
            _Field(
                ctrl: _phoneCtrl,
                label: 'Phone *',
                type: TextInputType.phone),
            const SizedBox(height: 10),
            _Field(
                ctrl: _emailCtrl,
                label: 'Email (optional)',
                type: TextInputType.emailAddress),
            const SizedBox(height: 10),
            _Field(ctrl: _addressCtrl, label: 'Address (optional)'),
            const SizedBox(height: 10),
            _Field(
              ctrl: _creditCtrl,
              label: 'Opening Credit Balance (₹)',
              type: const TextInputType.numberWithOptions(decimal: true),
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
                  if (_nameCtrl.text.trim().isEmpty ||
                      _phoneCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Name and phone are required')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok = await Provider.of<PurchaseProvider>(context,
                          listen: false)
                      .addSupplier(
                    name: _nameCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                    email: _emailCtrl.text.isEmpty
                        ? null
                        : _emailCtrl.text.trim(),
                    address: _addressCtrl.text.isEmpty
                        ? null
                        : _addressCtrl.text.trim(),
                    openingCredit:
                        double.tryParse(_creditCtrl.text) ?? 0,
                  );
                  setState(() => _loading = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Supplier added'
                            : 'Failed to add supplier')));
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

// ─── Tab 2: New Purchase ──────────────────────────────────────────────────────

class _NewPurchaseTab extends StatefulWidget {
  const _NewPurchaseTab({Key? key}) : super(key: key);

  @override
  State<_NewPurchaseTab> createState() => _NewPurchaseTabState();
}

class _NewPurchaseTabState extends State<_NewPurchaseTab> {
  final _formKey = GlobalKey<FormState>();
  Supplier? _supplier;
  final List<PurchaseBillItem> _items = [];
  PurchasePaymentType _paymentType = PurchasePaymentType.full;
  PaymentMode _paymentMode = PaymentMode.cash;
  final _partialAmtCtrl = TextEditingController();
  final _invoiceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _partialAmtCtrl.dispose();
    _invoiceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0, (s, i) => s + i.total);

  double get _paidAmount {
    switch (_paymentType) {
      case PurchasePaymentType.full:
        return _total;
      case PurchasePaymentType.partial:
        return double.tryParse(_partialAmtCtrl.text) ?? 0;
      case PurchasePaymentType.credit:
        return 0;
    }
  }

  void _addProduct(Product product) {
    setState(() {
      final idx = _items.indexWhere((i) => i.productId == product.id);
      if (idx != -1) {
        _items[idx].quantity++;
      } else {
        _items.add(PurchaseBillItem(
          productId: product.id,
          productName: product.name,
          quantity: 1,
          unitPrice: product.price,
        ));
      }
    });
  }

  Future<void> _submit() async {
    if (_supplier == null) {
      _snack('Please select a supplier');
      return;
    }
    if (_items.isEmpty) {
      _snack('Please add at least one product');
      return;
    }
    if (_paymentType == PurchasePaymentType.partial) {
      final amt = double.tryParse(_partialAmtCtrl.text) ?? 0;
      if (amt <= 0 || amt >= _total) {
        _snack('Partial amount must be between 0 and ₹${_total.toStringAsFixed(2)}');
        return;
      }
    }

    setState(() => _loading = true);
    final ok = await Provider.of<PurchaseProvider>(context, listen: false)
        .createPurchase(
      supplier: _supplier!,
      items: _items,
      paymentType: _paymentType,
      paidAmount: _paidAmount,
      paymentMode: _paymentType == PurchasePaymentType.credit
          ? null
          : _paymentMode,
      invoiceRef:
          _invoiceCtrl.text.isEmpty ? null : _invoiceCtrl.text,
      notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
    );
    setState(() => _loading = false);

    if (ok) {
      _snack('Purchase created & stock updated');
      _reset();
    } else {
      _snack('Failed to create purchase');
    }
  }

  void _reset() {
    setState(() {
      _supplier = null;
      _items.clear();
      _paymentType = PurchasePaymentType.full;
      _paymentMode = PaymentMode.cash;
      _partialAmtCtrl.clear();
      _invoiceCtrl.clear();
      _notesCtrl.clear();
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final purchaseProvider = Provider.of<PurchaseProvider>(context);
    final productProvider = Provider.of<ProductsProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Supplier + Invoice Ref in one row ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<Supplier>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Supplier',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    value: _supplier,
                    items: purchaseProvider.suppliers
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                '${s.name} (${s.phone})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (s) => setState(() => _supplier = s),
                    validator: (v) => v == null ? 'Select a supplier' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _invoiceCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Invoice Ref (optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.receipt_long),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Product Selection ──
            const Text('Add Products',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: productProvider.loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: productProvider.products.length,
                      itemBuilder: (ctx, i) {
                        final p = productProvider.products[i];
                        final inCart = _items
                            .any((item) => item.productId == p.id);
                        return ListTile(
                          dense: true,
                          title: Text(p.name),
                          subtitle: Text('₹${p.price}'),
                          trailing: inCart
                              ? const Icon(Icons.check_circle,
                                  color: Colors.green, size: 20)
                              : const Icon(Icons.add_circle_outline,
                                  size: 20),
                          onTap: () => _addProduct(p),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),

            // ── Cart Items ──
            if (_items.isNotEmpty) ...[
              const Text('Purchase Items',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ..._items.asMap().entries.map((entry) {
                final i = entry.key;
                final item = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              // Editable unit price
                              SizedBox(
                                height: 36,
                                child: TextFormField(
                                  initialValue:
                                      item.unitPrice.toStringAsFixed(2),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: '₹/unit',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                  ),
                                  onChanged: (v) => setState(() {
                                    item.unitPrice =
                                        double.tryParse(v) ?? item.unitPrice;
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Qty controls
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline,
                                  size: 20),
                              onPressed: item.quantity > 1
                                  ? () => setState(() => item.quantity--)
                                  : null,
                            ),
                            Text('${item.quantity}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline,
                                  size: 20),
                              onPressed: () =>
                                  setState(() => item.quantity++),
                            ),
                          ],
                        ),
                        // Total
                        SizedBox(
                          width: 64,
                          child: Text(
                            '₹${item.total.toStringAsFixed(0)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 20),
                          onPressed: () =>
                              setState(() => _items.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),

              // Stock update info
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2,
                        color: Colors.green.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Stock will be auto-updated for ${_items.length} product(s) upon save.',
                        style: TextStyle(
                            color: Colors.green.shade700, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Payment Type ──
            const Text('Payment',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: PurchasePaymentType.values.map((pt) {
                final sel = _paymentType == pt;
                return ChoiceChip(
                  label: Text(pt.label),
                  selected: sel,
                  selectedColor: pt == PurchasePaymentType.credit
                      ? Colors.orange
                      : Colors.blue,
                  labelStyle:
                      TextStyle(color: sel ? Colors.white : null),
                  onSelected: (_) =>
                      setState(() => _paymentType = pt),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),

            // Payment mode (not for credit)
            if (_paymentType != PurchasePaymentType.credit) ...[
              const Text('Payment Mode:',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: PaymentMode.values.map((mode) {
                  final sel = _paymentMode == mode;
                  return ChoiceChip(
                    avatar: Icon(_modeIcon(mode),
                        size: 16,
                        color: sel ? Colors.white : null),
                    label: Text(mode.label),
                    selected: sel,
                    selectedColor: Theme.of(context).primaryColor,
                    labelStyle:
                        TextStyle(color: sel ? Colors.white : null),
                    onSelected: (_) =>
                        setState(() => _paymentMode = mode),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],

            // Partial amount input
            if (_paymentType == PurchasePaymentType.partial) ...[
              TextFormField(
                controller: _partialAmtCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Partial Amount (₹) — Total: ₹${_total.toStringAsFixed(2)}',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.currency_rupee),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
            ],

            // ── Bill Summary ──
            if (_items.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _SummaryRow('Total Amount', '₹${_total.toStringAsFixed(2)}'),
                    _SummaryRow(
                        'Paid Now',
                        '₹${_paidAmount.toStringAsFixed(2)}',
                        valueColor: Colors.green),
                    if (_total - _paidAmount > 0)
                      _SummaryRow(
                          'Credit to Supplier',
                          '₹${(_total - _paidAmount).toStringAsFixed(2)}',
                          valueColor: Colors.red),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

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
                ElevatedButton.icon(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save),
                  label: const Text('Create Purchase Bill'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tab 3: History ───────────────────────────────────────────────────────────

class _HistoryTab extends StatefulWidget {
  const _HistoryTab({Key? key}) : super(key: key);

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  // 0=Purchases, 1=Returns
  int _view = 0;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PurchaseProvider>(context);

    return Column(
      children: [
        // View toggle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Purchases'),
                selected: _view == 0,
                onSelected: (_) => setState(() => _view = 0),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Returns'),
                selected: _view == 1,
                onSelected: (_) => setState(() => _view = 1),
              ),
              const Spacer(),
              Text(
                _view == 0
                    ? '${provider.purchases.length} bills'
                    : '${provider.returns.length} returns',
                style:
                    const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: provider.loading
              ? const Center(child: CircularProgressIndicator())
              : _view == 0
                  ? _buildPurchaseList(context, provider)
                  : _buildReturnList(provider),
        ),
      ],
    );
  }

  Widget _buildPurchaseList(BuildContext context, PurchaseProvider provider) {
    if (provider.purchases.isEmpty) {
      return const Center(child: Text('No purchase bills'));
    }
    return ListView.builder(
      itemCount: provider.purchases.length,
      itemBuilder: (ctx, i) {
        final bill = provider.purchases[i];
        return _PurchaseBillTile(
          bill: bill,
          onReturn: () => showDialog(
            context: context,
            builder: (_) => _PurchaseReturnDialog(original: bill),
          ),
        );
      },
    );
  }

  Widget _buildReturnList(PurchaseProvider provider) {
    if (provider.returns.isEmpty) {
      return const Center(child: Text('No returns'));
    }
    return ListView.builder(
      itemCount: provider.returns.length,
      itemBuilder: (ctx, i) {
        final ret = provider.returns[i];
        return Card(
          margin:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.orange.shade50,
              child: const Icon(Icons.undo, color: Colors.orange),
            ),
            title: Text(ret.supplierName,
                style:
                    const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bill #${ret.purchaseBillId}'),
                Text(_fmtDate(ret.date),
                    style: const TextStyle(fontSize: 12)),
                if (ret.notes != null)
                  Text(ret.notes!,
                      style: const TextStyle(
                          fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₹${ret.totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_modeIcon(ret.refundMode), size: 14),
                    const SizedBox(width: 4),
                    Text(ret.refundMode.label,
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Purchase Bill Tile ───────────────────────────────────────────────────────

class _PurchaseBillTile extends StatelessWidget {
  final PurchaseBill bill;
  final VoidCallback onReturn;

  const _PurchaseBillTile({required this.bill, required this.onReturn});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PurchaseProvider>(context, listen: false);

    Color statusColor;
    String statusLabel;
    if (bill.isFullyPaid) {
      statusColor = Colors.green;
      statusLabel = 'Paid';
    } else if (bill.isCredit) {
      statusColor = Colors.orange;
      statusLabel = 'Credit';
    } else {
      statusColor = Colors.blue;
      statusLabel = 'Partial';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Text(bill.supplierName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                _StatusBadge(label: statusLabel, color: statusColor),
              ],
            ),
            const SizedBox(height: 6),
            // Meta
            Wrap(
              spacing: 12,
              children: [
                _MetaChip(Icons.calendar_today, _fmtDate(bill.date)),
                if (bill.invoiceRef != null)
                  _MetaChip(Icons.receipt_long, bill.invoiceRef!),
                _MetaChip(Icons.shopping_bag,
                    '${bill.items.length} item(s)'),
              ],
            ),
            const SizedBox(height: 8),
            // Amounts
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('₹${bill.totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      if (!bill.isFullyPaid)
                        Text(
                            'Due: ₹${bill.balance.toStringAsFixed(2)}',
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12)),
                      if (bill.paymentMode != null)
                        Row(
                          children: [
                            Icon(_modeIcon(bill.paymentMode!),
                                size: 14,
                                color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(bill.paymentMode!.label,
                                style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12)),
                          ],
                        ),
                    ],
                  ),
                ),
                // Stock info
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ...bill.items.take(2).map((item) => Text(
                          '${item.productName}: +${item.quantity}',
                          style: TextStyle(
                              color: Colors.green.shade700,
                              fontSize: 11),
                        )),
                    if (bill.items.length > 2)
                      Text('+${bill.items.length - 2} more',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
                  ],
                ),
              ],
            ),
            if (bill.notes != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(bill.notes!,
                    style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontStyle: FontStyle.italic)),
              ),
            // Return action
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onReturn,
                icon: const Icon(Icons.undo, size: 16,
                    color: Colors.orange),
                label: const Text('Return',
                    style: TextStyle(color: Colors.orange)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Purchase Return Dialog ───────────────────────────────────────────────────

class _PurchaseReturnDialog extends StatefulWidget {
  final PurchaseBill original;
  const _PurchaseReturnDialog({required this.original});

  @override
  State<_PurchaseReturnDialog> createState() =>
      _PurchaseReturnDialogState();
}

class _PurchaseReturnDialogState extends State<_PurchaseReturnDialog> {
  late final List<_ReturnQtyEntry> _entries;
  PaymentMode _refundMode = PaymentMode.cash;
  final _notesCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _entries = widget.original.items
        .map((i) => _ReturnQtyEntry(
            item: i, ctrl: TextEditingController(text: '0')))
        .toList();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    for (final e in _entries) {
      e.ctrl.dispose();
    }
    super.dispose();
  }

  double get _returnTotal => _entries.fold(0.0, (s, e) {
        final qty = int.tryParse(e.ctrl.text) ?? 0;
        return s + (qty * e.item.unitPrice);
      });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Return — ${widget.original.supplierName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter return quantity per item:',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            ..._entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(e.item.productName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w500)),
                      ),
                      Text('Max: ${e.item.quantity}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 70,
                        child: TextField(
                          controller: e.ctrl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 8),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                )),
            const Divider(),
            Text(
              'Return Total: ₹${_returnTotal.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text('Refund via:',
                style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: PaymentMode.values.map((mode) {
                final sel = _refundMode == mode;
                return ChoiceChip(
                  avatar: Icon(_modeIcon(mode),
                      size: 16, color: sel ? Colors.white : null),
                  label: Text(mode.label),
                  selected: sel,
                  selectedColor: Theme.of(context).primaryColor,
                  labelStyle:
                      TextStyle(color: sel ? Colors.white : null),
                  onSelected: (_) =>
                      setState(() => _refundMode = mode),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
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
                  final returnItems = _entries
                      .map((e) {
                        final qty = int.tryParse(e.ctrl.text) ?? 0;
                        if (qty <= 0) return null;
                        return PurchaseBillItem(
                          productId: e.item.productId,
                          productName: e.item.productName,
                          quantity: qty.clamp(0, e.item.quantity),
                          unitPrice: e.item.unitPrice,
                        );
                      })
                      .whereType<PurchaseBillItem>()
                      .toList();

                  if (returnItems.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Enter qty > 0 for at least one item')));
                    return;
                  }
                  setState(() => _loading = true);
                  final ok =
                      await Provider.of<PurchaseProvider>(context,
                              listen: false)
                          .createReturn(
                    original: widget.original,
                    returnItems: returnItems,
                    refundMode: _refundMode,
                    notes: _notesCtrl.text.isEmpty
                        ? null
                        : _notesCtrl.text,
                  );
                  setState(() => _loading = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Return processed & stock updated'
                            : 'Failed to process return')));
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Process Return'),
        ),
      ],
    );
  }
}

class _ReturnQtyEntry {
  final PurchaseBillItem item;
  final TextEditingController ctrl;
  _ReturnQtyEntry({required this.item, required this.ctrl});
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final TextInputType type;

  const _Field({
    required this.ctrl,
    required this.label,
    this.type = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      );
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _SummaryRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                    fontSize: 13)),
          ],
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(12)),
        child: Text(label,
            style:
                const TextStyle(color: Colors.white, fontSize: 11)),
      );
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaChip(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey[600]),
          const SizedBox(width: 3),
          Text(text,
              style:
                  TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      );
}
