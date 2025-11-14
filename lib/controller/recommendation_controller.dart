import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecommendationsController extends GetxController {
  final RxBool loading = false.obs;
  final RxString error = "".obs;
  final RxList<Product> items = <Product>[].obs;

  Future<String> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token') ?? '';
  }

  Future<void> fetchForCart() async {
    loading.value = true;
    error.value = "";
    items.clear();

    try {
      final token = await _token();
      final uri = Uri.parse('${ApiService.baseUrl}/api/cart/recommendation');
      print(uri);
      final res = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        print(res.statusCode);
        print(res.body);
        final json = jsonDecode(res.body);
        final list = (json['data'] as List?) ?? [];
        items.assignAll(list.map((e) => Product.fromJson(e)).toList());
      } else {
        error.value = 'Failed: ${res.statusCode}';
        print(error.value);
      }
    } catch (e) {
      error.value = e.toString();
      print(error.value);
    } finally {
      loading.value = false;
    }
  }

  Future<void> fetchForProduct(String productId) async {
    if (productId.isEmpty) return;
    loading.value = true;
    error.value = "";
    items.clear();

    try {
      final token = await _token();
      final uri = Uri.parse(
        '${ApiService.baseUrl}/api/product/recommendations/$productId',
      );
      print('recommend product');
      print(uri);
      final res = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      print(res.statusCode);
      print(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final json = jsonDecode(res.body);
        final list = (json['data'] as List?) ?? [];
        items.assignAll(list.map((e) => Product.fromJson(e)).toList());
      } else {
        error.value = 'Failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }
}
