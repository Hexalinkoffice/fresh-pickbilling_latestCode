import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../Model/ProductModel.dart';
import '../../Provider/ProductProvider.dart';

// ─── Constants ────────────────────────────────────────────────────────────────

const _kUnits = ['piece', 'kg', 'g', 'litre', 'ml', 'box', 'pack', 'dozen'];

const _kCategories = [
  'Fruits',
  'Vegetables',
  'Dairy',
  'Bakery',
  'Meat',
  'Seafood',
  'Beverages',
  'Snacks',
  'Grains',
  'Frozen',
  'Personal Care',
  'Household',
  'Other',
];

// ─── Page ──────────────────────────────────────────────────────────────────────

class ProductManagementPage extends StatefulWidget {
  const ProductManagementPage({Key? key}) : super(key: key);

  @override
  State<ProductManagementPage> createState() => _ProductManagementPageState();
}

class _ProductManagementPageState extends State<ProductManagementPage> {
  final _search = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<ProductsProvider>(context, listen: false).fetchProducts());
    _search.addListener(() => setState(() => _searchText = _search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Product> _applySearch(List<Product> products) {
    if (_searchText.isEmpty) return products;
    final q = _searchText.toLowerCase();
    return products.where((p) =>
        p.name.toLowerCase().contains(q) ||
        p.category.toLowerCase().contains(q) ||
        p.barcode.contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProductsProvider>(context);
    final visible = _applySearch(provider.filteredProducts);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(108),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Column(
              children: [
                // Search bar
                TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search by name, category, barcode…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchText.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => _search.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Category chips
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: provider.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, i) {
                      final cat = provider.categories[i];
                      final selected = provider.selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: (_) => provider.setCategory(cat),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : null,
                          fontSize: 12,
                        ),
                        selectedColor: Theme.of(context).colorScheme.primary,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : visible.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inventory_2_outlined,
                          size: 64, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(
                        _searchText.isNotEmpty
                            ? 'No products match "$_searchText"'
                            : 'No products yet',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: provider.fetchProducts,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: visible.length,
                    itemBuilder: (context, i) =>
                        _ProductCard(product: visible[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductForm(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  void _showProductForm(BuildContext context, Product? product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductFormSheet(product: product),
    );
  }
}

// ─── Product Card ─────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  Color _expiryColor() {
    if (product.isExpired) return Colors.red;
    if (product.isExpiringSoon) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProductsProvider>(context, listen: false);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _showProductForm(context, product),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: name + actions
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (product.category.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              product.category,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.blue.shade700),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.qr_code, size: 18),
                    tooltip: 'Show Barcode',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    onPressed: () => _showBarcodeDialog(context, product),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    onPressed: () => _showProductForm(context, product),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    onPressed: () => _confirmDelete(context, provider),
                  ),
                ],
              ),
              // Row 2: prices
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _PriceChip(
                      label: 'Selling',
                      value: product.sellingPrice,
                      color: Colors.green),
                  _PriceChip(
                      label: 'Purchase',
                      value: product.purchasePrice,
                      color: Colors.blue),
                  if (product.hasDiscount)
                    _PriceChip(
                        label: 'Discount',
                        value: product.discountPrice,
                        color: Colors.orange),
                  if (product.gstPercent > 0)
                    _LabelChip(
                        label: 'GST',
                        value: '${product.gstPercent.toStringAsFixed(1)}%'),
                  _LabelChip(label: 'Unit', value: product.unit),
                ],
              ),
              // Row 3: expiry badge
              if (product.expiryDate != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      product.isExpired
                          ? Icons.warning
                          : Icons.calendar_today,
                      size: 14,
                      color: _expiryColor(),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      product.isExpired
                          ? 'Expired ${_formatDate(product.expiryDate!)}'
                          : product.isExpiringSoon
                              ? 'Expiring soon: ${_formatDate(product.expiryDate!)}'
                              : 'Expires: ${_formatDate(product.expiryDate!)}',
                      style: TextStyle(
                          fontSize: 12, color: _expiryColor()),
                    ),
                  ],
                ),
              ],
              // Barcode
              const SizedBox(height: 4),
              Text(
                product.barcode,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _showProductForm(BuildContext context, Product? product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductFormSheet(product: product),
    );
  }

  void _showBarcodeDialog(BuildContext context, Product p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(p.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 240,
              height: 100,
              child: CustomPaint(painter: _BarcodePainter(p.barcode)),
            ),
            const SizedBox(height: 8),
            Text(
              p.barcode,
              style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 16,
                  letterSpacing: 2),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: p.barcode));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Barcode copied')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, ProductsProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${product.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              final ok = await provider.deleteProduct(product.id);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to delete product')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ─── Price / Label chips ──────────────────────────────────────────────────────

class _PriceChip extends StatelessWidget {
  final String label;
  final double value;
  final MaterialColor color;
  const _PriceChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        Text('₹${value.toStringAsFixed(2)}',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color.shade700)),
      ],
    );
  }
}

class _LabelChip extends StatelessWidget {
  final String label;
  final String value;
  const _LabelChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        Text(value,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ─── Barcode Painter (EAN-13 style bars) ─────────────────────────────────────

class _BarcodePainter extends CustomPainter {
  final String code;
  const _BarcodePainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    if (code.isEmpty) return;

    // Simple visual: draw alternating bars with varying widths
    final chars = code.length;
    final totalBars = chars * 7 + 20;
    final barW = size.width / totalBars;

    var x = 0.0;
    // Guard bar
    canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
    x += barW * 2;
    canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
    x += barW * 2;

    for (var i = 0; i < code.length; i++) {
      final digit = int.tryParse(code[i]) ?? 0;
      final w1 = barW * (1 + (digit % 3));
      final w2 = barW * (1 + ((digit + 2) % 3));
      canvas.drawRect(Rect.fromLTWH(x, 0, w1, size.height), paint);
      x += w1 + barW;
      canvas.drawRect(
          Rect.fromLTWH(x, 0, w2, size.height * 0.85), paint);
      x += w2 + barW;
    }

    // Guard bar
    canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
    x += barW * 2;
    canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.code != code;
}

// ─── Product Form Bottom Sheet ────────────────────────────────────────────────

class _ProductFormSheet extends StatefulWidget {
  final Product? product;
  const _ProductFormSheet({this.product});

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _sellingPrice;
  late final TextEditingController _purchasePrice;
  late final TextEditingController _discountPrice;
  late final TextEditingController _gstPercent;
  late final TextEditingController _barcode;

  String _unit = 'piece';
  String _category = '';
  DateTime? _expiryDate;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _sellingPrice =
        TextEditingController(text: p != null ? p.sellingPrice.toString() : '');
    _purchasePrice =
        TextEditingController(text: p != null ? p.purchasePrice.toString() : '');
    _discountPrice =
        TextEditingController(text: p != null && p.discountPrice > 0 ? p.discountPrice.toString() : '');
    _gstPercent =
        TextEditingController(text: p != null && p.gstPercent > 0 ? p.gstPercent.toString() : '');
    _barcode = TextEditingController(text: p?.barcode ?? '');
    _unit = p?.unit ?? 'piece';
    _category = p?.category ?? '';
    _expiryDate = p?.expiryDate;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _description, _sellingPrice, _purchasePrice,
      _discountPrice, _gstPercent, _barcode
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _buildPayload() {
    final sp = double.tryParse(_sellingPrice.text) ?? 0;
    return {
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'category': _category,
      'barcode': _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
      'price': sp,           // server expects "price"
      'selling_price': sp,   // kept for compatibility
      'purchase_price': double.tryParse(_purchasePrice.text) ?? 0,
      'discount_price': double.tryParse(_discountPrice.text) ?? 0,
      'gst_percent': double.tryParse(_gstPercent.text) ?? 0,
      'unit': _unit,
      'expiry_date': _expiryDate?.toIso8601String(),
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final provider = Provider.of<ProductsProvider>(context, listen: false);
    final data = _buildPayload();

    bool ok;
    if (_isEdit) {
      ok = await provider.updateProduct(widget.product!.id, data);
    } else {
      ok = await provider.addProduct(data);
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Product updated' : 'Product added')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Failed to save product'),
            backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 90)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEdit ? 'Edit Product' : 'Add Product',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Name
              _field(
                controller: _name,
                label: 'Product Name *',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              // Description
              _field(
                controller: _description,
                label: 'Description',
                maxLines: 2,
              ),
              const SizedBox(height: 12),

              // Category dropdown
              DropdownButtonFormField<String>(
                value: _category.isEmpty ? null : _category,
                decoration: _inputDec('Category'),
                hint: const Text('Select category'),
                items: _kCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? ''),
              ),
              const SizedBox(height: 12),

              // Prices row
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _sellingPrice,
                      label: 'Selling Price ₹ *',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      numeric: true,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (double.tryParse(v) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      controller: _purchasePrice,
                      label: 'Purchase Price ₹',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      numeric: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Discount & GST row
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _discountPrice,
                      label: 'Discount Price ₹',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      numeric: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      controller: _gstPercent,
                      label: 'GST %',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      numeric: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Unit
              DropdownButtonFormField<String>(
                value: _unit,
                decoration: _inputDec('Unit'),
                items: _kUnits
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) => setState(() => _unit = v ?? 'piece'),
              ),
              const SizedBox(height: 12),

              // Barcode
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _barcode,
                      label: 'Barcode (auto-generated if empty)',
                      keyboardType: TextInputType.number,
                      numeric: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.qr_code),
                    tooltip: 'Preview barcode',
                    onPressed: _barcode.text.isNotEmpty
                        ? () => _previewBarcode(context)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Expiry date
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  _expiryDate == null
                      ? 'Set Expiry Date (optional)'
                      : 'Expiry: ${_expiryDate!.day.toString().padLeft(2, '0')}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.year}',
                ),
                trailing: _expiryDate != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () =>
                            setState(() => _expiryDate = null),
                      )
                    : null,
                onTap: _pickDate,
              ),

              const SizedBox(height: 16),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEdit ? 'Update Product' : 'Add Product',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _previewBarcode(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Barcode Preview'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 240,
              height: 80,
              child: CustomPaint(
                  painter: _BarcodePainter(_barcode.text.trim())),
            ),
            const SizedBox(height: 8),
            Text(_barcode.text.trim(),
                style: const TextStyle(
                    fontFamily: 'monospace', letterSpacing: 2)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool numeric = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: _inputDec(label),
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))]
          : null,
    );
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      );
}
