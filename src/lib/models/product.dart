class Product {
  final String id;
  final String name;
  final String flavour;
  final String size;
  final double priceMyr;
  final int stockCount;
  final String imageUrl;
  final DateTime? bestBefore;

  const Product({
    required this.id,
    required this.name,
    required this.flavour,
    required this.size,
    required this.priceMyr,
    required this.stockCount,
    required this.imageUrl,
    this.bestBefore,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      flavour: map['flavour'] ?? '',
      size: map['size'] ?? 'packet',
      priceMyr: (map['price_myr'] as num).toDouble(),
      stockCount: map['stock_count'] ?? 0,
      imageUrl: map['image_url'] ?? '',
      bestBefore: map['best_before'] == null
          ? null
          : DateTime.tryParse(map['best_before'].toString()),
    );
  }
}
