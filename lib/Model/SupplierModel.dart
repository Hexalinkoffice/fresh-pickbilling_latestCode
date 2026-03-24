class Supplier {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  double credit;

  Supplier({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.credit = 0.0,
  });

  factory Supplier.fromJson(Map<String, dynamic> json) {
    return Supplier(
      id: json['id'],
      name: json['name'],
      phone: json['phone'],
      email: json['email'],
      address: json['address'],
      credit: double.tryParse(json['credit'].toString()) ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'credit': credit,
    };
  }
}