// lib/controller/my_orders_controller.dart
import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/myorder_model.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../repository/widgets/custom_toast.dart';

class MyOrdersController extends GetxController {
  final isLoading = false.obs;
  final orders = <MyOrder>[].obs;
  final totalOrders = 0.obs;

  Future<void> fetchMyOrders(BuildContext context) async {
    try {
      isLoading.value = true;
      final prefs = await SharedPreferences.getInstance();

      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) {
        CustomToast.show(
          context: context,
          message: 'Please login first',
          color: Colors.orange,
        );
        return;
      }
      final res = await http.get(
        Uri.parse('https://lyno-shopping.vercel.app/api/orders/my'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode != 200) {
        isLoading.value = false;
        return;
      }

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['success'] == true) {
          final parsed = MyOrdersModel.fromJson(data);
          orders.assignAll(parsed.data);
          totalOrders.value = parsed.total;
        } else {
          CustomToast.show(
            context: context,
            message: data['message'] ?? "Something went wrong",
            color: Colors.orange,
          );
        }
      } else {
        CustomToast.show(
          context: context,
          message: "Error: ${res.statusCode}",
          color: Colors.redAccent,
        );
      }
    } catch (e) {
      CustomToast.show(
        context: context,
        message: "Failed to fetch orders",
        color: Colors.redAccent,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
