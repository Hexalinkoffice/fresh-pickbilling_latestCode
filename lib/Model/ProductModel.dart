class Product {
  final int id;
  final String name;
  final String description;
  final String category;
  final String barcode;
  final double sellingPrice;
  final double purchasePrice;
  final double discountPrice;
  final double gstPercent;
  final DateTime? expiryDate;
  final String unit;
  final String createdAt;
  final String updatedAt;

  Product({
    required this.id,
    required this.name,
    this.description = '',
    this.category = '',
    String? barcode,
    required this.sellingPrice,
    this.purchasePrice = 0,
    this.discountPrice = 0,
    this.gstPercent = 0,
    this.expiryDate,
    this.unit = 'piece',
    this.createdAt = '',
    this.updatedAt = '',
  }) : barcode = barcode ?? _autoBarcode(id);

  // ── Backward compatibility ──────────────────────────────────────────────────
  double get price => sellingPrice;

  // ── Computed ────────────────────────────────────────────────────────────────
  double get effectivePrice =>
      hasDiscount ? discountPrice : sellingPrice;
  double get discountAmt => sellingPrice - effectivePrice;
  double get discountPct => sellingPrice > 0
      ? ((sellingPrice - effectivePrice) / sellingPrice) * 100
      : 0;
  bool get hasDiscount =>
      discountPrice > 0 && discountPrice < sellingPrice;
  bool get isExpired =>
      expiryDate != null && expiryDate!.isBefore(DateTime.now());
  bool get isExpiringSoon =>
      expiryDate != null &&
      !isExpired &&
      expiryDate!.difference(DateTime.now()).inDays <= 30;

  // ── Barcode Auto-generate ───────────────────────────────────────────────────
  static String _autoBarcode(int id) {
    // Use abs() to avoid '-' in string; keep only last 9 digits so base = 12 chars
    final idStr = id.abs().toString();
    final trimmed = idStr.length > 9 ? idStr.substring(idStr.length - 9) : idStr.padLeft(9, '0');
    final base = '890$trimmed';
    return '$base${_checkDigit(base)}';
  }

  static int _checkDigit(String d12) {
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      sum += int.parse(d12[i]) * (i.isEven ? 1 : 3);
    }
    return (10 - (sum % 10)) % 10;
  }

  // ── JSON ────────────────────────────────────────────────────────────────────
  factory Product.fromJson(Map<String, dynamic> json) {
    final sp = double.tryParse(
            json['selling_price']?.toString() ??
            json['price']?.toString() ?? '0') ?? 0.0;
    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? '',
      barcode: json['barcode'],
      sellingPrice: sp,
      purchasePrice:
          double.tryParse(json['purchase_price']?.toString() ?? '0') ?? 0,
      discountPrice:
          double.tryParse(json['discount_price']?.toString() ?? '0') ?? 0,
      gstPercent:
          double.tryParse(json['gst_percent']?.toString() ?? '0') ?? 0,
      expiryDate: json['expiry_date'] != null
          ? DateTime.tryParse(json['expiry_date'])
          : null,
      unit: json['unit'] ?? 'piece',
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'category': category,
        'barcode': barcode,
        'price': sellingPrice,
        'selling_price': sellingPrice,
        'purchase_price': purchasePrice,
        'discount_price': discountPrice,
        'gst_percent': gstPercent,
        'expiry_date': expiryDate?.toIso8601String(),
        'unit': unit,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  Product copyWith({
    int? id,
    String? name,
    String? description,
    String? category,
    String? barcode,
    double? sellingPrice,
    double? purchasePrice,
    double? discountPrice,
    double? gstPercent,
    DateTime? expiryDate,
    bool clearExpiry = false,
    String? unit,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        category: category ?? this.category,
        barcode: barcode ?? this.barcode,
        sellingPrice: sellingPrice ?? this.sellingPrice,
        purchasePrice: purchasePrice ?? this.purchasePrice,
        discountPrice: discountPrice ?? this.discountPrice,
        gstPercent: gstPercent ?? this.gstPercent,
        expiryDate: clearExpiry ? null : (expiryDate ?? this.expiryDate),
        unit: unit ?? this.unit,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}
