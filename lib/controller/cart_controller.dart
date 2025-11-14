// lib/controller/cart_controller.dart
import 'dart:async';
import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/cart_model.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CartController extends GetxController {
  static const String getEndpoint = "/api/cart/get";
  static const String addEndpoint = "/api/cart/add";
  static const String updateQtyEndpoint = "/api/cart/update";
  static const String removeItemEndpoint = "/api/cart/item"; // + /:productId
  static const String countEndpoint = "/api/cart/count";

  final isLoading = false.obs;
  final cart = Rxn<CartModel>();
  final error = ''.obs;

  final isUnauthorized = false.obs;
  final RxInt count = 0.obs;
  final RxBool loading = false.obs;
  final hasFetchedOnce = false.obs;
  final lastError = ''.obs;
  final lastMessage = ''.obs;

  void _setError(String m) {
    lastError.value = m;
    lastMessage.value = '';
  }

  void _setMessage(String m) {
    lastMessage.value = m;
    lastError.value = '';
  }

  void _handle401() {
    isUnauthorized.value = true;
    cart.value = null;
    error.value = '';
  }

  Future<String> _getToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token') ?? '';
  }

  Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
  Future<void> fetchCart(BuildContext context) async {
    isLoading.value = true;
    isUnauthorized.value = false;
    error.value = '';

    try {
      final token = await _getToken();
      final internetOk = await ApiService.hasInternet(context);
      if (!internetOk) {
        error.value = 'No internet connection';
        return;
      }
      final uri = Uri.parse('${ApiService.baseUrl}$getEndpoint');
      final res = await http.get(uri, headers: _headers(token));

      if (res.statusCode == 200) {
        print(res.statusCode);
        print(res.body);
        final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};
        // payload = data['data'] or data itself
        final payload = (data is Map && data['data'] != null)
            ? data['data']
            : data;
        cart.value = CartModel.fromJson(payload);
      } else if (res.statusCode == 401) {
        _handle401();
      } else {
        error.value = 'Failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
      hasFetchedOnce.value = true;
    }
  }

  Future<bool> addToCart({
    required BuildContext context,
    required String productId,
    int qty = 1,
  }) async {
    if (productId.isEmpty) {
      _setError("Invalid product");
      CustomToast.show(
        context: context,
        message: "Invalid product",
        color: Colors.redAccent,
      );
      return false;
    }

    final token = await _getToken();
    if (token.isEmpty) {
      _handle401();
      CustomToast.show(
        context: context,
        message: "Please login first",
        color: Colors.orange,
      );
      return false;
    }

    isLoading.value = true;
    try {
      final uri = Uri.parse("${ApiService.baseUrl}$addEndpoint");
      final res = await http
          .post(
            uri,
            headers: _headers(token),
            body: jsonEncode({"productId": productId, "qty": qty}),
          )
          .timeout(const Duration(seconds: 15));

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};
      if (res.statusCode == 200 &&
          (data['success'] == true || data['ok'] == true)) {
        final payload = (data is Map && data['data'] != null)
            ? data['data']
            : data;
        cart.value = CartModel.fromJson(payload);

        _setMessage("Added to cart");
        await fetchCount();

        CustomToast.show(
          context: context,
          message: "Added to cart",
          color: Colors.green,
        );
        return true;
      } else if (res.statusCode == 401) {
        _handle401();
        CustomToast.show(
          context: context,
          message: "Please login first",
          color: Colors.orange,
        );
        return false;
      } else {
        final msg =
            (data is Map
                    ? (data['message'] ?? 'Failed to add to cart')
                    : 'Failed to add to cart')
                .toString();
        _setError(msg);
        CustomToast.show(context: context, message: msg, color: Colors.orange);
        return false;
      }
    } on TimeoutException {
      _setError("Request timed out");
      CustomToast.show(
        context: context,
        message: "Request timed out",
        color: Colors.orange,
      );
      return false;
    } catch (_) {
      _setError("Server connection failed");
      CustomToast.show(
        context: context,
        message: "Server connection failed",
        color: Colors.orange,
      );
      return false;
    } finally {
      isLoading.value = false;
      hasFetchedOnce.value = true;
    }
  }

  /// ---- UPDATE QTY ----
  Future<void> updateItemQty({
    required BuildContext context,
    required String productId,
    required int qty,
  }) async {
    if (qty < 1) {
      return await removeItem(context: context, productId: productId);
    }

    isLoading.value = true;
    try {
      final token = await _getToken();
      final uri = Uri.parse('${ApiService.baseUrl}$updateQtyEndpoint');

      final res = await http
          .patch(
            uri,
            headers: _headers(token),
            body: jsonEncode({"productId": productId, "qty": qty}),
          )
          .timeout(const Duration(seconds: 15));

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};

      if (res.statusCode == 200 &&
          (data['success'] == true || data['ok'] == true)) {
        final payload = (data is Map && data['data'] != null)
            ? data['data']
            : data;
        cart.value = CartModel.fromJson(payload);
        fetchCount();
        return;
      }

      if (res.statusCode == 401) {
        _handle401();
        CustomToast.show(
          context: context,
          message: "Please login first",
          color: Colors.orange,
        );
        return;
      }

      final msg =
          (data is Map
                  ? (data['message'] ?? 'Failed to update item')
                  : 'Failed to update item')
              .toString();

      CustomToast.show(context: context, message: msg, color: Colors.orange);
    } on TimeoutException {
      CustomToast.show(
        context: context,
        message: "Request timed out",
        color: Colors.orange,
      );
    } catch (err) {
      CustomToast.show(
        context: context,
        message: "Server connection failed",
        color: Colors.orange,
      );
    } finally {
      isLoading.value = false;
      hasFetchedOnce.value = true;
    }
  }

  /// ---- REMOVE ITEM ----
  Future<void> removeItem({
    required BuildContext context,
    required String productId,
  }) async {
    isLoading.value = true;
    try {
      final token = await _getToken();
      final uri = Uri.parse(
        '${ApiService.baseUrl}$removeItemEndpoint/$productId',
      );

      final res = await http
          .delete(uri, headers: _headers(token))
          .timeout(const Duration(seconds: 15));

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};

      if (res.statusCode == 200 &&
          (data['success'] == true || data['ok'] == true)) {
        final payload = (data is Map && data['data'] != null)
            ? data['data']
            : data;
        cart.value = CartModel.fromJson(payload);

        CustomToast.show(
          context: context,
          message: "Item removed from cart",
          color: Colors.green,
        );
      } else if (res.statusCode == 401) {
        _handle401();
        CustomToast.show(
          context: context,
          message: "Please login first",
          color: Colors.orange,
        );
      } else {
        final msg =
            (data is Map
                    ? (data['message'] ?? 'Failed to remove item')
                    : 'Failed to remove item')
                .toString();
        CustomToast.show(context: context, message: msg, color: Colors.orange);
      }
    } on TimeoutException {
      CustomToast.show(
        context: context,
        message: "Request timed out",
        color: Colors.orange,
      );
    } catch (_) {
      CustomToast.show(
        context: context,
        message: "Server connection failed",
        color: Colors.orange,
      );
    } finally {
      isLoading.value = false;
      hasFetchedOnce.value = true;
    }
  }

  /// ---- BADGE COUNT ONLY ----
  Future<void> fetchCount() async {
    try {
      loading.value = true;
      final token = await _getToken();
      final resp = await http.get(
        Uri.parse('${ApiService.baseUrl}$countEndpoint'),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': "Bearer $token",
        },
      );

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(resp.body);
        if (data['success'] == true) {
          count.value = data['data']?['count'] ?? 0;
        }
      }
    } finally {
      loading.value = false;
    }
  }

  /// convenience after add/update/remove
  Future<void> refreshAfterCartChange() async {
    await fetchCount();
  }

  // ----- computed getters for UI -----

  int get totalItems =>
      cart.value?.items.fold<int>(0, (s, it) => s + it.quantity) ?? 0;

  num get subtotal => cart.value?.subTotal ?? 0;

  num get total => cart.value?.total ?? subtotal;

  String get currency => cart.value?.currency ?? '\$';
}
