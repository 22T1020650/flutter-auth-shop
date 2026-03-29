import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CartService {
  CartService._();

  static final CartService instance = CartService._();
  static const String _cartKey = 'shopping_cart';

  Future<List<Map<String, dynamic>>> getCartItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return [];
    }

    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> addToCart({
    required int productId,
    required String title,
    required double price,
    required String thumbnail,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await getCartItems();

    final index = items.indexWhere((item) => item['productId'] == productId);
    if (index >= 0) {
      final oldQty = (items[index]['quantity'] as num?)?.toInt() ?? 1;
      items[index]['quantity'] = oldQty + 1;
    } else {
      items.add({
        'productId': productId,
        'title': title,
        'price': price,
        'thumbnail': thumbnail,
        'quantity': 1,
      });
    }

    await prefs.setString(_cartKey, jsonEncode(items));
  }

  Future<void> increaseQuantity(int productId) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await getCartItems();
    final index = items.indexWhere((item) => item['productId'] == productId);

    if (index >= 0) {
      final oldQty = (items[index]['quantity'] as num?)?.toInt() ?? 1;
      items[index]['quantity'] = oldQty + 1;
      await prefs.setString(_cartKey, jsonEncode(items));
    }
  }

  Future<void> decreaseQuantity(int productId) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await getCartItems();
    final index = items.indexWhere((item) => item['productId'] == productId);

    if (index >= 0) {
      final oldQty = (items[index]['quantity'] as num?)?.toInt() ?? 1;
      if (oldQty <= 1) {
        items.removeAt(index);
      } else {
        items[index]['quantity'] = oldQty - 1;
      }
      await prefs.setString(_cartKey, jsonEncode(items));
    }
  }

  Future<void> removeFromCart(int productId) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await getCartItems();
    items.removeWhere((item) => item['productId'] == productId);
    await prefs.setString(_cartKey, jsonEncode(items));
  }

  Future<int> getCartCount() async {
    final items = await getCartItems();
    int total = 0;
    for (final item in items) {
      total += (item['quantity'] as num?)?.toInt() ?? 0;
    }
    return total;
  }
}
