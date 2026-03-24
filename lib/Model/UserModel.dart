// Simple in-memory models
class UserModel {
  final String id;
  final String name;
  final String phone;
  final String email;


  UserModel({required this.id, required this.name, required this.phone, required this.email});
}


class ProductModel {
  final String id;
  final String name;
  double price;


  ProductModel({required this.id, required this.name, required this.price});
}


class SelectedProduct {
  final ProductModel product;
  int quantity;

  SelectedProduct({required this.product, this.quantity = 1});

  double get total => product.price * quantity;
}