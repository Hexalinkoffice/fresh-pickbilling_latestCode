import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/ProductModel.dart';
import '../../Model/UserModel.dart';
import '../../Provider/ProductProvider.dart';
import '../Bill/BillPage.dart';

class ProductListPage extends StatefulWidget {
  final UserModel user;

  const ProductListPage({Key? key, required this.user}) : super(key: key);

  @override
  _ProductListPageState createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final Map<String, TextEditingController> quantityControllers = {};
  final Map<String, TextEditingController> controllers = {};
  final Map<String, int> productQuantities = {};
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';

  late UserModel currentUser;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => Provider.of<ProductsProvider>(context, listen: false).fetchProducts(),
    );
    currentUser = widget.user;
    _searchController.addListener(
      () => setState(() => searchQuery = _searchController.text.toLowerCase()),
    );
  }

  @override
  void dispose() {
    for (var c in controllers.values) c.dispose();
    for (var c in quantityControllers.values) c.dispose();
    _searchController.dispose();
    super.dispose();
  }

  int get _selectedCount =>
      productQuantities.values.fold(0, (s, v) => s + (v > 0 ? 1 : 0));

  List<Map<String, dynamic>> _buildSelected(List<Product> allProducts) =>
      productQuantities.entries.where((e) => e.value > 0).map((e) {
        final p = allProducts.firstWhere((p) => p.id.toString() == e.key);
        return {
          'productId': p.id,
          'productName': p.name,
          'price': p.effectivePrice,
          'quantity': e.value,
        };
      }).toList();

  void _goToBill(List<Product> allProducts) {
    final selected = _buildSelected(allProducts);
    if (selected.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BillPage(user: widget.user, selectedProducts: selected),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProductsProvider>(context);

    final visible = provider.filteredProducts.where((p) {
      if (searchQuery.isEmpty) return true;
      return p.name.toLowerCase().contains(searchQuery) ||
          p.category.toLowerCase().contains(searchQuery) ||
          p.barcode.contains(searchQuery);
    }).toList();

    return WillPopScope(
      onWillPop: () async {
        if (_selectedCount == 0) {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('No Products Selected'),
              content: const Text('Go back without selecting any products?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
              ],
            ),
          );
          return ok ?? false;
        }
        Navigator.pop(context, _buildSelected(provider.products));
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Product List'),
          actions: [
            // Cart count
            if (_selectedCount > 0)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: TextButton.icon(
                  onPressed: () => _showSelectedProductsDialog(context, provider),
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: Text('$_selectedCount'),
                ),
              ),
            // Go to bill
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                tooltip: 'Proceed to Bill',
                onPressed: _selectedCount > 0 ? () => _goToBill(provider.products) : null,
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(108),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Column(
                children: [
                  // Search bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, category, barcode…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => _searchController.clear(),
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
                      itemBuilder: (_, i) {
                        final cat = provider.categories[i];
                        final sel = provider.selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: sel,
                          onSelected: (_) => provider.setCategory(cat),
                          labelStyle: TextStyle(
                            color: sel ? Colors.white : null,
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
                        const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          searchQuery.isNotEmpty
                              ? 'No products match "$searchQuery"'
                              : 'No products yet',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: provider.fetchProducts,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: visible.length,
                      itemBuilder: (_, i) {
                        final product = visible[i];
                        final pid = product.id.toString();
                        final qty = productQuantities[pid] ?? 0;
                        final selected = qty > 0;

                        // keep controller in sync
                        if (!quantityControllers.containsKey(pid)) {
                          quantityControllers[pid] =
                              TextEditingController(text: qty.toString());
                        } else if (quantityControllers[pid]!.text != qty.toString()) {
                          quantityControllers[pid]!.text = qty.toString();
                        }

                        return _ProductSelectCard(
                          product: product,
                          qty: qty,
                          qtyCtrl: quantityControllers[pid]!,
                          selected: selected,
                          onDecrement: () => setState(() {
                            if (qty > 0) productQuantities[pid] = qty - 1;
                          }),
                          onIncrement: () => setState(() {
                            productQuantities[pid] = qty + 1;
                          }),
                          onQtyChanged: (v) {
                            final parsed = int.tryParse(v);
                            if (parsed != null && parsed >= 0) {
                              setState(() => productQuantities[pid] = parsed);
                            }
                          },
                        );
                      },
                    ),
                  ),
      ),
    );
  }

  void _showSelectedProductsDialog(
    BuildContext context,
    ProductsProvider provider,
  ) {
    final selectedProductsWithQty = productQuantities.entries
        .where((entry) => entry.value > 0)
        .map((entry) {
          final product = provider.products.firstWhere(
            (p) => p.id.toString() == entry.key,
          );
          return {
            'productId': product.id,
            'productName': product.name,
            'Brand': product.description,
            'price': double.tryParse(product.price.toString()) ?? 0.0,
            'quantity': entry.value,
          };
        })
        .toList();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Selected Products"),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: selectedProductsWithQty.isEmpty
                ? const Text("No products selected")
                : ListView.builder(
                    itemCount: selectedProductsWithQty.length,
                    itemBuilder: (context, index) {
                      final product = selectedProductsWithQty[index];
                      final productId = product['productId'].toString();
                      return buildProductCard(product, productId);
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context, selectedProductsWithQty); // Return list
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  // Reusable widget for selected product card inside the dialog
  Widget buildProductCard(Map<String, dynamic> product, String productId) {
    controllers.putIfAbsent(
      productId,
      () => TextEditingController(
        text: productQuantities[productId]?.toString() ?? "1",
      ),
    );

    final controller = controllers[productId]!;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              product['productName'].toString(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            // Text(
            //   "Brand: ${product['Brand']} | Price: ₹${product['price'] ?? ''}",
            // ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () {
                        setState(() {
                          if ((productQuantities[productId] ?? 1) > 1) {
                            productQuantities[productId] =
                                productQuantities[productId]! - 1;
                            controller.text = productQuantities[productId]
                                .toString();
                          }
                        });
                      },
                    ),
                    SizedBox(
                      width: 50,
                      child: TextField(
                        controller: controller,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 6),
                        ),
                        onChanged: (val) {
                          final qty = int.tryParse(val) ?? 1;
                          setState(() {
                            productQuantities[productId] = qty;
                          });
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () {
                        setState(() {
                          productQuantities[productId] =
                              (productQuantities[productId] ?? 0) + 1;
                          controller.text = productQuantities[productId]
                              .toString();
                        });
                      },
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      productQuantities.remove(productId);
                      controllers.remove(productId)?.dispose();
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Product selection card (same layout as ProductManagementPage) ─────────────

class _ProductSelectCard extends StatelessWidget {
  final Product product;
  final int qty;
  final TextEditingController qtyCtrl;
  final bool selected;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String> onQtyChanged;

  const _ProductSelectCard({
    required this.product,
    required this.qty,
    required this.qtyCtrl,
    required this.selected,
    required this.onDecrement,
    required this.onIncrement,
    required this.onQtyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: selected
            ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: name + category badge + selected badge
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      if (product.category.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Container(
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
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '×$qty',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Row 2: price info + qty stepper
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _PriceChip(
                          label: 'Price',
                          value: '₹${product.effectivePrice.toStringAsFixed(2)}',
                          color: Colors.green),
                      if (product.gstPercent > 0)
                        _PriceChip(
                            label: 'GST',
                            value: '${product.gstPercent.toStringAsFixed(0)}%',
                            color: Colors.orange),
                      if (product.unit.isNotEmpty)
                        _PriceChip(
                            label: 'Unit',
                            value: product.unit,
                            color: Colors.purple),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepBtn(icon: Icons.remove, onTap: onDecrement),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 48,
                      height: 32,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                        onChanged: onQtyChanged,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _StepBtn(icon: Icons.add, onTap: onIncrement),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PriceChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        Text(value,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ],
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
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
          border: Border.all(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16,
            color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
