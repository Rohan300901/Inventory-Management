class Product {
  final int? id;
  final String hsn;
  final String productDescription;
  final String packing;
  final int quantity;
  final String batchNo;
  final String expiry;
  final double mrp;
  final double rate;
  final double igst;
  final double amount;
  final DateTime createdAt;

  Product({
    this.id,
    required this.hsn,
    required this.productDescription,
    required this.packing,
    required this.quantity,
    required this.batchNo,
    required this.expiry,
    required this.mrp,
    required this.rate,
    required this.igst,
    required this.amount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hsn': hsn,
      'product_description': productDescription,
      'packing': packing,
      'quantity': quantity,
      'batch_no': batchNo,
      'expiry': expiry,
      'mrp': mrp,
      'rate': rate,
      'igst': igst,
      'amount': amount,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  static Product fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      hsn: map['hsn'],
      productDescription: map['product_description'],
      packing: map['packing'],
      quantity: map['quantity'],
      batchNo: map['batch_no'],
      expiry: map['expiry'],
      mrp: map['mrp'],
      rate: map['rate'],
      igst: map['igst'],
      amount: map['amount'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
    );
  }

  Product copyWith({
    int? id,
    String? hsn,
    String? productDescription,
    String? packing,
    int? quantity,
    String? batchNo,
    String? expiry,
    double? mrp,
    double? rate,
    double? igst,
    double? amount,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      hsn: hsn ?? this.hsn,
      productDescription: productDescription ?? this.productDescription,
      packing: packing ?? this.packing,
      quantity: quantity ?? this.quantity,
      batchNo: batchNo ?? this.batchNo,
      expiry: expiry ?? this.expiry,
      mrp: mrp ?? this.mrp,
      rate: rate ?? this.rate,
      igst: igst ?? this.igst,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}