import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../../Model/BillModel.dart';
import '../../Model/PaymentModel.dart';
import '../../Model/UserModel.dart';
import '../../Provider/BillProvider.dart';
import '../../Provider/PaymentProvider.dart';
import '../../Utils/AppUtils.dart';
import '../../Utils/NetworkUtils.dart';
import '../Poducts/ProductListPage.dart';
import 'BillDetailsPage.dart';

// ─── Mutable bill item ─────────────────────────────────────────────────────────

class _Item {
  final int productId;
  final String productName;
  double unitPrice;
  int qty;
  double itemDiscountPct; // per-item discount %

  _Item({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    this.qty = 1,
    this.itemDiscountPct = 0,
  });

  double get lineTotal => qty * unitPrice * (1 - itemDiscountPct / 100);

  /// Reconstruct from held bill itemsData map
  factory _Item.fromHeld(Map<String, dynamic> m) => _Item(
        productId: m['productId'] as int,
        productName: m['productName'] as String,
        unitPrice: (m['unitPrice'] as num).toDouble(),
        qty: (m['qty'] as num).toInt(),
        itemDiscountPct: (m['itemDiscountPct'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toHeld() => {
        'productId': productId,
        'productName': productName,
        'unitPrice': unitPrice,
        'qty': qty,
        'itemDiscountPct': itemDiscountPct,
      };
}

// ─── BillPage ──────────────────────────────────────────────────────────────────

class BillPage extends StatefulWidget {
  final UserModel user;
  final List<Map<String, dynamic>> selectedProducts;
  final HoldBill? resumedBill;

  const BillPage({
    Key? key,
    required this.user,
    required this.selectedProducts,
    this.resumedBill,
  }) : super(key: key);

  @override
  State<BillPage> createState() => _BillPageState();
}

class _BillPageState extends State<BillPage> {
  late String _invoiceNo;
  late List<_Item> _items;
  final _billDiscCtrl = TextEditingController(text: '0');
  final _gstCtrl      = TextEditingController(text: '0');
  final _cashCtrl     = TextEditingController(text: '0');
  final _upiCtrl      = TextEditingController(text: '0');
  final _cardCtrl     = TextEditingController(text: '0');
  final _bankCtrl     = TextEditingController(text: '0');
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final bp = context.read<BillProvider>();

    if (widget.resumedBill != null) {
      final h = widget.resumedBill!;
      _invoiceNo = h.invoiceNo;
      _items = h.itemsData.map(_Item.fromHeld).toList();
      _billDiscCtrl.text = h.billDiscountPct.toString();
      _gstCtrl.text = h.gstPct.toString();
      _cashCtrl.text = (h.cashAmt).toString();
      _upiCtrl.text  = (h.upiAmt).toString();
      _cardCtrl.text = (h.cardAmt).toString();
      _bankCtrl.text = (h.bankAmt).toString();
      bp.removeHoldBill(_invoiceNo);
    } else {
      _invoiceNo = bp.generateInvoiceNo();
      _items = widget.selectedProducts
          .map((p) => _Item(
                productId: p['productId'] as int,
                productName: p['productName'] as String,
                unitPrice: (p['price'] as num).toDouble(),
                qty: (p['quantity'] as num?)?.toInt() ?? 1,
              ))
          .toList();
    }
  }

  @override
  void dispose() {
    _billDiscCtrl.dispose();
    _gstCtrl.dispose();
    _cashCtrl.dispose();
    _upiCtrl.dispose();
    _cardCtrl.dispose();
    _bankCtrl.dispose();
    super.dispose();
  }

  // ── Computed totals ────────────────────────────────────────────────────────

  double get _subtotal => _items.fold(0, (s, i) => s + i.qty * i.unitPrice);
  double get _itemDiscountTotal =>
      _items.fold(0, (s, i) => s + i.qty * i.unitPrice * i.itemDiscountPct / 100);
  double get _afterItemDiscount => _subtotal - _itemDiscountTotal;
  double get _billDiscPct => double.tryParse(_billDiscCtrl.text) ?? 0;
  double get _billDiscAmt => _afterItemDiscount * _billDiscPct / 100;
  double get _taxableAmount => _afterItemDiscount - _billDiscAmt;
  double get _gstPct => double.tryParse(_gstCtrl.text) ?? 0;
  double get _gstAmt => _taxableAmount * _gstPct / 100;
  double get _grandTotal => _taxableAmount + _gstAmt;

  // ── Split payment ──────────────────────────────────────────────────────────

  double get _cashAmt => double.tryParse(_cashCtrl.text) ?? 0;
  double get _upiAmt  => double.tryParse(_upiCtrl.text)  ?? 0;
  double get _cardAmt => double.tryParse(_cardCtrl.text) ?? 0;
  double get _bankAmt => double.tryParse(_bankCtrl.text) ?? 0;
  double get _totalPaid => _cashAmt + _upiAmt + _cardAmt + _bankAmt;
  double get _balanceDue => _grandTotal - _totalPaid;
  bool   get _isFullyPaid => _balanceDue <= 0.009;

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _addMoreProducts() async {
    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductListPage(user: widget.user),
      ),
    );
    if (result == null || result.isEmpty) return;
    setState(() {
      for (final p in result) {
        final id = p['productId'] as int;
        final existing = _items.indexWhere((i) => i.productId == id);
        if (existing != -1) {
          _items[existing].qty += (p['quantity'] as num?)?.toInt() ?? 1;
        } else {
          _items.add(_Item(
            productId: id,
            productName: p['productName'] as String,
            unitPrice: (p['price'] as num).toDouble(),
            qty: (p['quantity'] as num?)?.toInt() ?? 1,
          ));
        }
      }
    });
  }

  void _holdBill() {
    final held = HoldBill(
      invoiceNo: _invoiceNo,
      customerName: widget.user.name,
      customerPhone: widget.user.phone,
      customerEmail: widget.user.email,
      customerId: widget.user.id,
      itemsData: _items.map((i) => i.toHeld()).toList(),
      billDiscountPct: _billDiscPct,
      gstPct: _gstPct,
      cashAmt: _cashAmt,
      upiAmt: _upiAmt,
      cardAmt: _cardAmt,
      bankAmt: _bankAmt,
      holdAt: DateTime.now(),
    );
    context.read<BillProvider>().holdBill(held);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bill on hold. Resume it from Hold Bills.')),
    );
  }

  Future<void> _saveBill() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Add at least one product.')));
      return;
    }
    setState(() => _saving = true);
    try {
      String? token = await AppUtil.getToken();
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${NetworkUtils.BASE_URL}${NetworkUtils.BILL_URL}'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.fields['name'] = widget.user.name;
      request.fields['phone_no'] = widget.user.phone;
      request.fields['email_id'] = widget.user.email;
      request.fields['bill_date'] =
          DateTime.now().toIso8601String().substring(0, 10);
      request.fields['branch_id'] = '1';
      request.fields['paid'] = _isFullyPaid ? '1' : '0';
      request.fields['invoice_no'] = _invoiceNo;
      request.fields['bill_discount'] = _billDiscPct.toStringAsFixed(2);
      request.fields['gst_percent'] = _gstPct.toStringAsFixed(2);
      request.fields['grand_total'] = _grandTotal.toStringAsFixed(2);
      request.fields['cash_amount'] = _cashAmt.toStringAsFixed(2);
      request.fields['upi_amount']  = _upiAmt.toStringAsFixed(2);
      request.fields['card_amount'] = _cardAmt.toStringAsFixed(2);
      request.fields['bank_amount'] = _bankAmt.toStringAsFixed(2);
      request.fields['total_paid']  = _totalPaid.toStringAsFixed(2);

      for (int i = 0; i < _items.length; i++) {
        request.fields['product_id[$i]'] = _items[i].productId.toString();
        request.fields['quantity[$i]'] = _items[i].qty.toString();
        request.fields['price[$i]'] = _items[i].unitPrice.toStringAsFixed(2);
        request.fields['item_discount[$i]'] =
            _items[i].itemDiscountPct.toStringAsFixed(2);
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      debugPrint('saveBill status: ${response.statusCode}');
      debugPrint('saveBill body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final billResponse = BillResponse.fromJson(json);

        // Record split payment in PaymentProvider so it shows in History tab
        final splits = <PaymentSplit>[
          if (_cashAmt > 0)
            PaymentSplit(mode: PaymentMode.cash, amount: _cashAmt),
          if (_upiAmt > 0)
            PaymentSplit(mode: PaymentMode.upi, amount: _upiAmt),
          if (_cardAmt > 0)
            PaymentSplit(mode: PaymentMode.card, amount: _cardAmt),
          if (_bankAmt > 0)
            PaymentSplit(mode: PaymentMode.bankTransfer, amount: _bankAmt),
        ];
        if (splits.isNotEmpty) {
          await context.read<PaymentProvider>().recordPayment(
                customerName: widget.user.name,
                customerPhone: widget.user.phone,
                totalAmount: _grandTotal,
                splits: splits,
                billId: billResponse.bill.id,
                notes: 'Bill #${billResponse.bill.id} — $_invoiceNo',
              );
        }

        await context.read<BillProvider>().fetchBillHistory();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BillDetailsPage(billId: billResponse.bill.id),
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save bill: ${response.statusCode}')),
        );
      }
    } catch (e) {
      debugPrint('saveBill error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showEditItemDialog(int idx) {
    final item = _items[idx];
    final qtyCtrl = TextEditingController(text: item.qty.toString());
    final priceCtrl =
        TextEditingController(text: item.unitPrice.toStringAsFixed(2));
    final discCtrl =
        TextEditingController(text: item.itemDiscountPct.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.productName, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField('Quantity', qtyCtrl, numeric: true),
            const SizedBox(height: 8),
            _dialogField('Unit Price (₹)', priceCtrl, numeric: true),
            const SizedBox(height: 8),
            _dialogField('Item Discount (%)', discCtrl, numeric: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _items[idx].qty =
                    int.tryParse(qtyCtrl.text) ?? item.qty;
                _items[idx].unitPrice =
                    double.tryParse(priceCtrl.text) ?? item.unitPrice;
                _items[idx].itemDiscountPct =
                    double.tryParse(discCtrl.text) ?? item.itemDiscountPct;
              });
              Navigator.pop(ctx);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController ctrl,
      {bool numeric = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_invoiceNo),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_shopping_cart),
            tooltip: 'Add more products',
            onPressed: _addMoreProducts,
          ),
          IconButton(
            icon: const Icon(Icons.pause_circle_outline),
            tooltip: 'Hold Bill',
            onPressed: _holdBill,
          ),
        ],
      ),
      body: Column(
        children: [
          // Customer header
          _CustomerHeader(user: widget.user),
          // Items list
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add products'),
                      onPressed: _addMoreProducts,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    itemCount: _items.length,
                    itemBuilder: (_, i) => _ItemCard(
                      item: _items[i],
                      onEdit: () => _showEditItemDialog(i),
                      onDelete: () => setState(() => _items.removeAt(i)),
                      onQtyChanged: (delta) => setState(() {
                        final newQty = _items[i].qty + delta;
                        if (newQty > 0) _items[i].qty = newQty;
                      }),
                    ),
                  ),
          ),
          // Summary panel
          _SummaryPanel(
            subtotal: _subtotal,
            itemDiscountTotal: _itemDiscountTotal,
            afterItemDiscount: _afterItemDiscount,
            billDiscCtrl: _billDiscCtrl,
            billDiscAmt: _billDiscAmt,
            taxableAmount: _taxableAmount,
            gstCtrl: _gstCtrl,
            gstAmt: _gstAmt,
            grandTotal: _grandTotal,
            cashCtrl: _cashCtrl,
            upiCtrl: _upiCtrl,
            cardCtrl: _cardCtrl,
            bankCtrl: _bankCtrl,
            totalPaid: _totalPaid,
            balanceDue: _balanceDue,
            isFullyPaid: _isFullyPaid,
            saving: _saving,
            onChanged: () => setState(() {}),
            onCancel: () => Navigator.pop(context),
            onSave: _saveBill,
          ),
        ],
      ),
    );
  }
}

// ─── Customer header ───────────────────────────────────────────────────────────

class _CustomerHeader extends StatelessWidget {
  final UserModel user;
  const _CustomerHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.indigo.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.indigo.shade200,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                if (user.phone.isNotEmpty)
                  Text(user.phone,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.black54)),
                if (user.email.isNotEmpty)
                  Text(user.email,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Item card ─────────────────────────────────────────────────────────────────

class _ItemCard extends StatelessWidget {
  final _Item item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(int delta) onQtyChanged;

  const _ItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onQtyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Name + price info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.productName,
                      style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '₹${item.unitPrice.toStringAsFixed(2)}'
                    '${item.itemDiscountPct > 0 ? '  −${item.itemDiscountPct.toStringAsFixed(0)}%' : ''}',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // Qty stepper
            _StepBtn(icon: Icons.remove, onTap: () => onQtyChanged(-1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('${item.qty}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            _StepBtn(icon: Icons.add, onTap: () => onQtyChanged(1)),
            const SizedBox(width: 8),
            // Line total
            SizedBox(
              width: 72,
              child: Text(
                '₹${item.lineTotal.toStringAsFixed(2)}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            // Actions
            IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: onEdit,
                visualDensity: VisualDensity.compact),
            IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: Colors.red),
                onPressed: onDelete,
                visualDensity: VisualDensity.compact),
          ],
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 16),
      ),
    );
  }
}

// ─── Summary panel ─────────────────────────────────────────────────────────────

class _SummaryPanel extends StatelessWidget {
  final double subtotal;
  final double itemDiscountTotal;
  final double afterItemDiscount;
  final TextEditingController billDiscCtrl;
  final double billDiscAmt;
  final double taxableAmount;
  final TextEditingController gstCtrl;
  final double gstAmt;
  final double grandTotal;
  // split payment
  final TextEditingController cashCtrl;
  final TextEditingController upiCtrl;
  final TextEditingController cardCtrl;
  final TextEditingController bankCtrl;
  final double totalPaid;
  final double balanceDue;
  final bool isFullyPaid;
  final bool saving;
  final VoidCallback onChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _SummaryPanel({
    required this.subtotal,
    required this.itemDiscountTotal,
    required this.afterItemDiscount,
    required this.billDiscCtrl,
    required this.billDiscAmt,
    required this.taxableAmount,
    required this.gstCtrl,
    required this.gstAmt,
    required this.grandTotal,
    required this.cashCtrl,
    required this.upiCtrl,
    required this.cardCtrl,
    required this.bankCtrl,
    required this.totalPaid,
    required this.balanceDue,
    required this.isFullyPaid,
    required this.saving,
    required this.onChanged,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: const Offset(0, -2))
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Totals ────────────────────────────────────────────────────────
          _row('Subtotal', subtotal),
          if (itemDiscountTotal > 0)
            _row('Item Discounts', -itemDiscountTotal, color: Colors.green),
          _discountRow(
            label: 'Bill Discount',
            ctrl: billDiscCtrl,
            suffix: '%',
            displayText: '−₹${billDiscAmt.toStringAsFixed(2)}',
            displayColor: Colors.green,
          ),
          const SizedBox(height: 4),
          _discountRow(
            label: 'GST',
            ctrl: gstCtrl,
            suffix: '%',
            displayText: '+₹${gstAmt.toStringAsFixed(2)}',
            displayColor: Colors.orange,
          ),
          const Divider(height: 16),
          _row('Grand Total', grandTotal,
              bold: true, fontSize: 16, color: Colors.indigo.shade700),
          const Divider(height: 16),

          // ── Split Payment ─────────────────────────────────────────────────
          Row(
            children: [
              const Icon(Icons.payments_outlined, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              const Text('Payment',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const Spacer(),
              // Quick-fill button
              TextButton(
                onPressed: () {
                  cashCtrl.text = grandTotal.toStringAsFixed(2);
                  upiCtrl.text  = '0';
                  cardCtrl.text = '0';
                  bankCtrl.text = '0';
                  onChanged();
                },
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: const Text('Fill Cash',
                    style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _paymentRow(Icons.money,          'Cash',     cashCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _paymentRow(Icons.phone_android,  'UPI',      upiCtrl)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: _paymentRow(Icons.credit_card,    'Card',     cardCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _paymentRow(Icons.account_balance,'Bank',     bankCtrl)),
            ],
          ),
          const SizedBox(height: 8),

          // ── Balance row ───────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isFullyPaid
                  ? Colors.green.shade50
                  : Colors.red.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                  color: isFullyPaid ? Colors.green : Colors.red),
            ),
            child: Row(
              children: [
                Icon(
                  isFullyPaid ? Icons.check_circle : Icons.warning_amber,
                  size: 15,
                  color: isFullyPaid ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 6),
                Text(
                  isFullyPaid ? 'Fully Paid' : 'Balance Due',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: isFullyPaid ? Colors.green : Colors.red),
                ),
                const Spacer(),
                Text(
                  isFullyPaid
                      ? '₹${totalPaid.toStringAsFixed(2)}'
                      : '₹${balanceDue.toStringAsFixed(2)}',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isFullyPaid ? Colors.green : Colors.red),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ── Action buttons ────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: saving ? null : onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Save Bill'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentRow(
      IconData icon, String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: Colors.grey.shade600),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade800)),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: const TextStyle(fontSize: 14, color: Colors.black87),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFAAAAAA)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.indigo, width: 1.5),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }

  Widget _discountRow({
    required String label,
    required TextEditingController ctrl,
    required String suffix,
    required String displayText,
    required Color displayColor,
  }) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        const Spacer(),
        SizedBox(
          width: 70,
          child: TextField(
            controller: ctrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              isDense: true,
              suffixText: suffix,
              border: const OutlineInputBorder(),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            ),
            onChanged: (_) => onChanged(),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: Text(
            displayText,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13, color: displayColor),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, double amount,
      {bool bold = false, double fontSize = 13, Color? color}) {
    final style = TextStyle(
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text('₹${amount.abs().toStringAsFixed(2)}', style: style),
        ],
      ),
    );
  }
}
