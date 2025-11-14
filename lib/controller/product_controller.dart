import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProductController extends GetxController {
  ProductController({required this.categoryId});
  final String categoryId;

  RxBool isLoading = false.obs;
  RxString error = ''.obs;
  RxList<Product> items = <Product>[].obs;

  int _page = 1;
  final int _limit = 20;
  bool _hasMore = true;

  Future<void> fetchInitial(BuildContext context) async {
    _page = 1;
    _hasMore = true;
    items.clear();
    await _fetch(context);
  }

  Future<void> fetchMore(BuildContext context) async {
    if (!_hasMore || isLoading.value) return;
    _page += 1;
    await _fetch(context, append: true);
  }

  Future<void> _fetch(BuildContext context, {bool append = false}) async {
    try {
      isLoading.value = true;
      error.value = '';

      final resp = await ApiService.getRequest(
        context: context,
        endpoint: "api/product/get",
        query: {
          "category": categoryId,
          "activeOnly": "true",
          "page": _page.toString(),
          "limit": _limit.toString(),
          "sort": "new",
        },
      );

      if (resp == null) return;

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final list = (data['data'] as List?) ?? [];
        final parsed = list.map((e) => Product.fromJson(e)).toList();
        if (append) {
          items.addAll(parsed);
        } else {
          items.assignAll(parsed);
        }
        final total = data['total'] ?? 0;
        _hasMore = items.length < total;
      } else {
        final Map<String, dynamic> err = jsonDecode(
          resp.body.isNotEmpty ? resp.body : '{}',
        );
        error.value = err['message'] ?? "Failed to load products";
        CustomToast.show(
          context: context,
          message: error.value,
          color: Colors.red,
        );
      }
    } catch (e) {
      error.value = e.toString();
      CustomToast.show(
        context: context,
        message: error.value,
        color: Colors.redAccent,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
