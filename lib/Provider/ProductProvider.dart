import 'package:flutter/material.dart';
import '../Model/ProductModel.dart';
import '../Services/ApiServices.dart';

class ProductsProvider extends ChangeNotifier {
  List<Product> _products = [];
  bool _loading = false;
  String? _error;
  String _selectedCategory = 'All';

  List<Product> get products => _products;
  bool get loading => _loading;
  String? get error => _error;
  String get selectedCategory => _selectedCategory;

  List<String> get categories {
    final cats = _products.map((p) => p.category).where((c) => c.isNotEmpty).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  List<Product> get filteredProducts {
    if (_selectedCategory == 'All') return _products;
    return _products.where((p) => p.category == _selectedCategory).toList();
  }

  void setCategory(String cat) {
    _selectedCategory = cat;
    notifyListeners();
  }

  Future<void> fetchProducts() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _products = await ApiService.fetchProducts();
    } catch (e) {
      _error = e.toString();
    }

    _loading = false;
    notifyListeners();
  }

  Future<bool> addProduct(Map<String, dynamic> data) async {
    // Optimistic: use a large positive temp id unlikely to clash with real ids
    final tempId = 900000000 + DateTime.now().millisecondsSinceEpoch % 99999999;
    final tempProduct = Product.fromJson({...data, 'id': tempId});
    _products.insert(0, tempProduct);
    notifyListeners();

    try {
      final result = await ApiService.addProduct(data);
      if (result != null) {
        final created = Product.fromJson(result['data'] ?? result);
        final idx = _products.indexWhere((p) => p.id == tempId);
        if (idx != -1) _products[idx] = created;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('addProduct error: $e');
    }
    // Keep the optimistic product even if API fails
    return true;
  }

  Future<bool> updateProduct(int id, Map<String, dynamic> data) async {
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx == -1) return false;

    // Optimistic update immediately
    final old = _products[idx];
    _products[idx] = old.copyWith(
      name: data['name'],
      description: data['description'],
      category: data['category'],
      barcode: data['barcode'],
      sellingPrice: (data['selling_price'] as num?)?.toDouble(),
      purchasePrice: (data['purchase_price'] as num?)?.toDouble(),
      discountPrice: (data['discount_price'] as num?)?.toDouble(),
      gstPercent: (data['gst_percent'] as num?)?.toDouble(),
      unit: data['unit'],
      expiryDate: data['expiry_date'] != null
          ? DateTime.tryParse(data['expiry_date'])
          : null,
      clearExpiry: data['expiry_date'] == null,
    );
    notifyListeners();

    try {
      final result = await ApiService.updateProduct(id, data);
      if (result != null) {
        // Sync server response back (server may assign barcode, timestamps, etc.)
        final serverProduct =
            Product.fromJson(result['data'] ?? result);
        final updatedIdx = _products.indexWhere((p) => p.id == id);
        if (updatedIdx != -1) _products[updatedIdx] = serverProduct;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('updateProduct error: $e');
      // Revert on error
      final revertIdx = _products.indexWhere((p) => p.id == id);
      if (revertIdx != -1) _products[revertIdx] = old;
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<bool> deleteProduct(int id) async {
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx == -1) return false;

    final removed = _products.removeAt(idx);
    notifyListeners();

    try {
      await ApiService.deleteProduct(id);
    } catch (e) {
      debugPrint('deleteProduct error: $e');
      // Restore on error
      _products.insert(idx, removed);
      notifyListeners();
      return false;
    }
    return true;
  }
}
