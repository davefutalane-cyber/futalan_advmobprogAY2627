import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../constants.dart';
import '../models/cart.dart';
import '../models/product.dart';

class CartService {
  static final CartService _instance = CartService._internal();

  factory CartService() => _instance;

  CartService._internal();

  final ValueNotifier<int> cartUpdates = ValueNotifier<int>(0);
  List<Cart> _cachedCarts = [];
  int? _cachedUserId;

  List<Cart> get cachedCarts => List.unmodifiable(_cachedCarts);

  Future<List<Cart>> getAllCarts() async {
    final response = await http.get(Uri.parse('$host/carts'));

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      final List cartsJson = data['carts'] ?? [];
      return cartsJson.map((json) => Cart.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load carts');
    }
  }

  Future<List<Cart>> getCartsByUserId(int userId) async {
    if (_cachedUserId == userId && _cachedCarts.isNotEmpty) {
      return cachedCarts;
    }

    final response = await http.get(Uri.parse('$host/carts/user/$userId'));

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      final List cartsJson = data['carts'] ?? [];
      if (_cachedUserId == userId && _cachedCarts.isNotEmpty) {
        return cachedCarts;
      }

      _cachedUserId = userId;
      _cachedCarts = cartsJson.map((json) => Cart.fromJson(json)).toList();
      return cachedCarts;
    } else {
      throw Exception('Failed to load user cart');
    }
  }

  Future<void> addProductToCart({
    required Product product,
    required int userId,
  }) async {
    if (_cachedUserId != userId) {
      _cachedUserId = userId;
      _cachedCarts = [];
    }

    final cart = _cachedCarts.isNotEmpty
        ? _cachedCarts.first
        : Cart(
            id: 0,
            products: const [],
            total: 0,
            discountedTotal: 0,
            userId: userId,
            totalProducts: 0,
            totalQuantity: 0,
          );

    final products = [...cart.products];
    final index = products.indexWhere((item) => item.id == product.id);

    if (index >= 0) {
      products[index] = _recalculateProduct(
        products[index].copyWith(quantity: products[index].quantity + 1),
      );
    } else {
      products.add(
        _recalculateProduct(
          CartProduct(
            id: product.id,
            title: product.title,
            price: product.price,
            quantity: 1,
            total: product.price,
            discountPercentage: product.discountPercentage,
            discountedTotal: product.price,
            thumbnail: product.thumbnail,
          ),
        ),
      );
    }

    _cachedCarts = [_recalculateCart(cart.copyWith(products: products))];
    _notifyCartChanged();
  }

  void updateProductQuantity({
    required int productId,
    required int userId,
    required int quantity,
  }) {
    if (_cachedCarts.isEmpty) {
      return;
    }

    final cart = _cachedCarts.first;
    final products = cart.products
        .where((product) => quantity > 0 || product.id != productId)
        .map((product) {
          if (product.id != productId) {
            return product;
          }

          return _recalculateProduct(product.copyWith(quantity: quantity));
        })
        .toList();

    _cachedCarts = [_recalculateCart(cart.copyWith(products: products))];
    _cachedUserId = userId;
    _notifyCartChanged();
  }

  Cart _recalculateCart(Cart cart) {
    final total = cart.products.fold<double>(
      0,
      (sum, product) => sum + product.total,
    );
    final discountedTotal = cart.products.fold<double>(
      0,
      (sum, product) => sum + product.discountedTotal,
    );
    final totalQuantity = cart.products.fold<int>(
      0,
      (sum, product) => sum + product.quantity,
    );

    return cart.copyWith(
      total: total,
      discountedTotal: discountedTotal,
      totalProducts: cart.products.length,
      totalQuantity: totalQuantity,
    );
  }

  CartProduct _recalculateProduct(CartProduct product) {
    final total = product.price * product.quantity;
    final discountedTotal =
        total * (1 - (product.discountPercentage.clamp(0, 100) / 100));

    return product.copyWith(total: total, discountedTotal: discountedTotal);
  }

  void _notifyCartChanged() {
    cartUpdates.value++;
  }

  Future<Cart> addCart({
    required int userId,
    required int productId,
    required int quantity,
  }) async {
    final response = await http.post(
      Uri.parse('$host/carts/add'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'products': [
          {'id': productId, 'quantity': quantity},
        ],
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      return Cart.fromJson(data);
    } else {
      throw Exception('Failed to add cart');
    }
  }
}
