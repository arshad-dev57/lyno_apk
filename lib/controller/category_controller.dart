import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category_models.dart';

class CategoryController extends GetxController {
  RxBool isLoading = false.obs;
  RxString error = ''.obs;
  RxList<CategoryGroupModel> groups = <CategoryGroupModel>[].obs;

  Future<void> fetchCatalog(BuildContext context) async {
    try {
      isLoading.value = true;
      error.value = '';
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final resp = await ApiService.getRequest(
        context: context,
        endpoint: "api/category/catalog",
      );

      if (resp == null) {
        error.value = "No response";
        return;
      }

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final List list = (data['data'] ?? []) as List;
        groups.assignAll(
          list.map((e) => CategoryGroupModel.fromJson(e)).toList(),
        );
      } else {
        final Map<String, dynamic> err = jsonDecode(
          resp.body.isNotEmpty ? resp.body : '{}',
        );
        error.value = err['message'] ?? "Failed to load catalog";
        CustomToast.show(
          context: context,
          message: error.value,
          color: Colors.red,
        );
        print(error.value);
      }
    } catch (e) {
      error.value = e.toString();
      CustomToast.show(
        context: context,
        message: error.value,
        color: Colors.redAccent,
      );
      print(error.value);
    } finally {
      isLoading.value = false;
    }
  }
}
