import 'dart:async';
import 'dart:convert';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/models/cart_model.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OrderController extends GetxController {
  final isPlacing = false.obs;
  final lastError = ''.obs;
  final lastMessage = ''.obs;
  final lastOrder = Rxn<Map<String, dynamic>>();

  Future<bool> placeOrder({
    required BuildContext context,
    required String id,
    required String sku,
    required String name,
    required String phone,
    required String line1,
    required String city,
    required String state,
    required String postalCode,
    required String image,
    required num price,
    required num mrp,
    required int quantity,
    String? line2,
    String country = 'PK',
    String paymentMethod = 'cod',
    CartModel? cartOverride,
  }) async {
    lastError.value = '';
    lastMessage.value = '';
    isPlacing.value = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) {
        CustomToast.show(
          context: context,
          message: 'Please login first',
          color: Colors.orange,
        );
        return false;
      }

      // optional cart reference
      final cart = cartOverride ?? Get.find<CartController>().cart.value;
      if (cart == null) {
        CustomToast.show(
          context: context,
          message: 'Your cart is empty',
          color: Colors.orange,
        );
        return false;
      }

      final address = {
        "name": name,
        "phone": phone,
        "line1": line1,
        "line2": line2 ?? "",
        "city": city,
        "state": state,
        "postalCode": postalCode,
        "country": country,
      };

      final items = [
        {
          "product": id,
          "title": name,
          "sku": sku,
          "image": image,
          "priceSale": price,
          "priceMrp": mrp,
          "currency": "PKR",
          "qty": quantity,
        },
      ];

      final body = jsonEncode({
        "items": items,
        "address": address,
        "paymentMethod": paymentMethod,
      });

      final uri = Uri.parse('https://lyno-shopping.vercel.app/api/orders');
      final res = await http
          .post(
            uri,
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
            body: body,
          )
          .timeout(const Duration(seconds: 20));
      print(res.body);

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};

      if (res.statusCode == 200 &&
          (data['success'] == true || data['ok'] == true)) {
        lastOrder.value = data['data'] ?? {};
        CustomToast.show(
          context: context,
          message: "Order placed successfully!",
          color: Colors.green,
        );
        return true;
      } else {
        final msg = (data is Map && data['message'] != null)
            ? data['message'].toString()
            : 'Failed to place order';
        CustomToast.show(context: context, message: msg, color: Colors.orange);
        return false;
      }
    } on TimeoutException {
      CustomToast.show(
        context: context,
        message: 'Request timed out',
        color: Colors.orange,
      );
      return false;
    } catch (e) {
      CustomToast.show(
        context: context,
        message: 'Server connection failed',
        color: Colors.redAccent,
      );
      return false;
    } finally {
      isPlacing.value = false;
    }
  }
}
