import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Model/ProductModel.dart';
import '../../Model/CustomerModel.dart';
import '../../Provider/ProductProvider.dart';
import '../../Provider/CustomerProvider.dart';
import '../../Services/ApiServices.dart';

class CreateBillPage extends StatefulWidget {
  const CreateBillPage({Key? key}) : super(key: key);

  @override
  State<CreateBillPage> createState() => _CreateBillPageState();
}

class _CreateBillPageState extends State<CreateBillPage> {
  final _formKey = GlobalKey<FormState>();
  CustomerModel? _selectedCustomer;
  List<Map<String, dynamic>> _billItems = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductsProvider>(context, listen: false).fetchProducts();
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
    });
  }

  void _addProduct(Product product) {
    setState(() {
      // Check if product already exists
      final existingIndex = _billItems.indexWhere((item) => item['product'].id == product.id);
      if (existingIndex != -1) {
        _billItems[existingIndex]['quantity'] += 1;
      } else {
        _billItems.add({
          'product': product,
          'quantity': 1,
          'price': product.price,
        });
      }
    });
  }

  void _removeProduct(int index) {
    setState(() {
      _billItems.removeAt(index);
    });
  }

  void _updateQuantity(int index, int quantity) {
    if (quantity <= 0) return;
    setState(() {
      _billItems[index]['quantity'] = quantity;
    });
  }

  double _calculateTotal() {
    return _billItems.fold(0.0, (total, item) => total + (item['price'] * item['quantity']));
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a customer')),
      );
      return;
    }
    if (_billItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one product')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final billData = {
        'customer_id': _selectedCustomer!.id,
        'branch_id': 1, // Assuming default branch
        'items': _billItems.map((item) => {
          'product_id': item['product'].id,
          'quantity': item['quantity'],
          'price': item['price'],
        }).toList(),
      };

      final response = await ApiService.createBill(billData);

      if (response != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bill created successfully!')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create bill')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductsProvider>(context);
    final customerProvider = Provider.of<CustomerProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Create New Bill'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveBill,
            child: Text(
              'Save',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Customer Selection
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<CustomerModel>(
                decoration: InputDecoration(
                  labelText: 'Select Customer',
                  border: OutlineInputBorder(),
                ),
                value: _selectedCustomer,
                items: customerProvider.customers.map((customer) {
                  return DropdownMenuItem(
                    value: customer,
                    child: Text('${customer.name} (${customer.phone})'),
                  );
                }).toList(),
                onChanged: (customer) {
                  setState(() => _selectedCustomer = customer);
                },
                validator: (value) => value == null ? 'Please select a customer' : null,
              ),
            ),

            // Products Section
            Expanded(
              child: Column(
                children: [
                  // Product List
                  Container(
                    height: 200,
                    child: productProvider.loading
                        ? Center(child: CircularProgressIndicator())
                        : ListView.builder(
                            itemCount: productProvider.products.length,
                            itemBuilder: (context, index) {
                              final product = productProvider.products[index];
                              return ListTile(
                                title: Text(product.name),
                                subtitle: Text('₹${product.price}'),
                                trailing: IconButton(
                                  icon: Icon(Icons.add),
                                  onPressed: () => _addProduct(product),
                                ),
                              );
                            },
                          ),
                  ),

                  Divider(),

                  // Bill Items
                  Expanded(
                    child: ListView.builder(
                      itemCount: _billItems.length,
                      itemBuilder: (context, index) {
                        final item = _billItems[index];
                        final product = item['product'] as Product;
                        final quantity = item['quantity'] as int;
                        final price = item['price'] as double;

                        return Card(
                          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(product.name),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Row(
                                    children: [
                                      IconButton(
                                        icon: Icon(Icons.remove),
                                        onPressed: quantity > 1
                                            ? () => _updateQuantity(index, quantity - 1)
                                            : null,
                                      ),
                                      Text('$quantity'),
                                      IconButton(
                                        icon: Icon(Icons.add),
                                        onPressed: () => _updateQuantity(index, quantity + 1),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text('₹${(price * quantity).toStringAsFixed(2)}'),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete),
                                  onPressed: () => _removeProduct(index),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Total
                  Container(
                    padding: EdgeInsets.all(16),
                    color: Colors.grey.shade100,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: ₹${_calculateTotal().toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _saveBill,
                          child: _isLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text('Save Bill'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}