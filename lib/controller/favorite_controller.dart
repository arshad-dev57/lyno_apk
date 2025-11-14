import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/favotires_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FavoriteController extends GetxController {
  static const String toggleEndpoint = '/api/favorites/toggle';
  static const String listEndpoint = '/api/favorites';

  final isLoading = false.obs;
  final error = ''.obs;
  final favorites = <FavoriteProduct>[].obs;
  final favoriteIds = <String>{}.obs;

  // @override
  // void onInit() {
  //   super.onInit();
  //   fetchFavorites();
  // }

  Future<String> _getToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token') ?? '';
  }

  Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  // ---- main fetch ----
  Future<void> fetchFavorites(BuildContext context) async {
    isLoading.value = true;
    error.value = '';

    try {
      final token = await _getToken();
      if (token.isEmpty) {
        favorites.clear();
        favoriteIds.clear();
        return;
      }
      final internetOk = await ApiService.hasInternet(context);
      if (!internetOk) {
        error.value = 'No internet connection';
        return;
      }
      final uri = Uri.parse('${ApiService.baseUrl}$listEndpoint');
      final res = await http.get(uri, headers: _headers(token));

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);

        // parse the FULL response into our model
        final favResponse = Favorite.fromJson(body);

        // store product list
        favorites.assignAll(favResponse.data);

        // rebuild the id set
        favoriteIds
          ..clear()
          ..addAll(favResponse.data.map((p) => p.id));
      } else if (res.statusCode == 401) {
        // unauthorized => treat as logged out
        favorites.clear();
        favoriteIds.clear();
      } else {
        error.value = 'Failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool?> toggleFavorite(String productId) async {
    if (productId.isEmpty) return null;

    try {
      final token = await _getToken();
      if (token.isEmpty) return null;

      final uri = Uri.parse('${ApiService.baseUrl}$toggleEndpoint');
      final res = await http.post(
        uri,
        headers: _headers(token),
        body: jsonEncode({'productId': productId}),
      );

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);

        if (body is Map && body['ok'] == true && body['favorited'] != null) {
          final bool nowFav = body['favorited'] == true;

          if (nowFav) {
            // just added -> add id locally
            favoriteIds.add(productId);
            // (optional) you could also refetchFavorites() or insert product manually
          } else {
            // removed -> update lists
            favoriteIds.remove(productId);
            favorites.removeWhere((p) => p.id == productId);
          }

          return nowFav;
        } else {
          error.value = body['message']?.toString() ?? 'Invalid response';
          return null;
        }
      } else if (res.statusCode == 401) {
        // not logged in
        return null;
      } else {
        error.value = 'Failed: ${res.statusCode}';
        return null;
      }
    } catch (e) {
      error.value = e.toString();
      return null;
    }
  }

  // check if specific product is favorited
  bool isFavorited(String productId) => favoriteIds.contains(productId);
}
