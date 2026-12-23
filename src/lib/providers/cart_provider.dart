import 'package:flutter/material.dart';

import '../models/product.dart';

class CartItem {
  final Product product;
  final String selectedSize;
  int quantity;

  CartItem({required this.product, this.selectedSize = 'Small', this.quantity = 1});

  double get unitPrice => product.priceMyr + (selectedSize == 'Large' ? 4.00 : 0.00);
  double get subtotal => unitPrice * quantity;
  String get cartItemId => '${product.id}_$selectedSize';
}

class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => Map.unmodifiable(_items);
  int get totalItemCount => _items.values.fold(0, (sum, item) => sum + item.quantity);
  int get totalProducts => _items.length;
  double get totalAmount => _items.values.fold(0.0, (sum, item) => sum + item.subtotal);

  int getQuantity(String productId, {String selectedSize = 'Small'}) =>
      _items['${productId}_$selectedSize']?.quantity ?? 0;

  bool addItem(Product product, {String selectedSize = 'Small'}) {
    final key = '${product.id}_$selectedSize';
    if (getQuantity(product.id, selectedSize: selectedSize) >= product.stockCount) return false;
    if (_items.containsKey(key)) {
      _items[key]!.quantity++;
    } else {
      _items[key] = CartItem(product: product, selectedSize: selectedSize);
    }
    notifyListeners();
    return true;
  }

  void removeOneItem(String productId, {String selectedSize = 'Small'}) {
    final key = '${productId}_$selectedSize';
    final item = _items[key];
    if (item == null) return;
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(key);
    }
    notifyListeners();
  }

  void removeItem(String productId, {String selectedSize = 'Small'}) {
    _items.remove('${productId}_$selectedSize');
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
