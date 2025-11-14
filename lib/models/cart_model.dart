// lib/models/cart_model.dart
// ya phir agar tum abhi controller_model.dart use kar rahe ho
// to us file ka content pura replace karo isse.

import 'package:ecommerc_ui_kit/models/product_model.dart';

/// ---------- helpers ----------

T? _as<T>(dynamic v) => v is T ? v : null;

num _numVal(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

int _intVal(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

class CartItem {
  final String id;
  final String name;
  final String? image;
  final num price;
  final num priceMrp;
  final String currency;
  final int quantity;
  final Product? productFull;

  CartItem({
    required this.id,
    required this.name,
    this.image,
    required this.price,
    required this.priceMrp,
    required this.currency,
    required this.quantity,
    required this.productFull,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    Product? parsedFull;
    final pf = json['productFull'];
    if (pf is Map<String, dynamic>) {
      parsedFull = Product.fromJson(pf);
    }

    return CartItem(
      id:
          _as<String>(json['product']) ??
          _as<String>(json['_id']) ??
          _as<String>(json['id']) ??
          '',
      name: _as<String>(json['title']) ?? _as<String>(json['name']) ?? 'Item',
      image: _as<String>(json['image']),
      price: _numVal(json['priceSale'] ?? json['price'] ?? json['priceMrp']),
      priceMrp: _numVal(json['priceMrp']),
      currency: _as<String>(json['currency']) ?? '\$',
      quantity: _intVal(json['qty'] ?? json['quantity']),
      productFull: parsedFull,
    );
  }
}

class CartModel {
  final List<CartItem> items;

  final num subTotal;
  final num discount;
  final num tax;
  final num total;
  final String currency;

  CartModel({
    required this.items,
    required this.subTotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.currency,
  });

  factory CartModel.fromJson(Map<String, dynamic> json) {
    // sometimes API returns {success:true, data:{...}}
    // sometimes maybe directly {...}
    final root = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    // items list
    final rawItems = (root['items'] is List) ? root['items'] as List : const [];
    final parsedItems = rawItems
        .whereType<Map<String, dynamic>>()
        .map(CartItem.fromJson)
        .toList();

    return CartModel(
      items: parsedItems,
      subTotal: _numVal(root['subTotal']),
      discount: _numVal(root['discount']),
      tax: _numVal(root['tax']),
      total: _numVal(root['grandTotal'] ?? root['total']),
      currency: _as<String>(root['currency']) ?? '\$',
    );
  }
}
