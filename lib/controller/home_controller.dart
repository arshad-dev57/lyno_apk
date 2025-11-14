import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/home_category.dart';
import '../repository/widgets/custom_toast.dart';

class HomeController extends GetxController {
  final categories = <HomeCategory>[].obs;
  final isLoading = false.obs;
  final error = RxnString();
  final username = ''.obs;
  @override
  void onInit() {
    fetchCategories();
    super.onInit();
  }

  bool onlyActive = true;

  Future<void> getusername() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    username.value = prefs.getString('name') ?? '';
  }

  Future<void> fetchCategories() async {
    isLoading.value = true;
    error.value = null;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await ApiService.getRequest(
      endpoint: 'api/category/categories',
      context: Get.context!,
    );

    if (res == null) {
      isLoading.value = false;
      error.value = 'No response';
      return;
    }

    try {
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final map = jsonDecode(res.body);
        if (map is Map && map['success'] == true && map['data'] is List) {
          var list = (map['data'] as List)
              .map((e) => HomeCategory.fromMap(e as Map<String, dynamic>))
              .toList();

          if (onlyActive) list = list.where((e) => e.isActive).toList();

          // sort by 'order' then title
          list.sort((a, b) {
            final byOrder = a.order.compareTo(b.order);
            return byOrder != 0
                ? byOrder
                : a.title.toLowerCase().compareTo(b.title.toLowerCase());
          });

          categories.assignAll(list);
        } else {
          error.value = 'Unexpected response';
          CustomToast.show(
            context: Get.context!,
            message: 'Unexpected response',
            color: Colors.orange,
          );
        }
      } else {
        // try to show server message if present
        String msg = 'HTTP ${res.statusCode}';
        try {
          final m = jsonDecode(res.body);
          if (m is Map && m['message'] is String) msg = m['message'];
        } catch (_) {}
        error.value = msg;
        CustomToast.show(
          context: Get.context!,
          message: msg,
          color: Colors.red,
        );
      }
    } catch (e) {
      error.value = e.toString();
      CustomToast.show(
        context: Get.context!,
        message: 'Parsing failed',
        color: Colors.redAccent,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshCategories(BuildContext context) async {
    await fetchCategories();
  }
}
