// lib/controller/product_controller.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:ecommerc_ui_kit/models/product_model.dart';

class SearchableProductController extends GetxController {
  static const String baseUrl = "http://192.168.100.189:5000";

  final String? categoryId;
  final String? initialQuery;

  SearchableProductController({this.categoryId, this.initialQuery});

  // state
  final RxBool isLoading = false.obs;
  final RxString error = "".obs;
  final RxList<Product> items = <Product>[].obs;

  int _page = 1;
  bool _hasMore = true;
  String _activeQuery = "";

  bool get canLoadMore => _hasMore && !isLoading.value;

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> fetchInitial(BuildContext context) async {
    items.clear();
    _page = 1;
    _hasMore = true;
    error.value = "";

    if ((initialQuery ?? "").trim().isNotEmpty) {
      _activeQuery = initialQuery!.trim();
      await _fetch(page: _page, q: _activeQuery);
    } else if ((categoryId ?? "").trim().isNotEmpty) {
      await _fetch(page: _page, categoryId: categoryId);
    } else {
      await _fetch(page: _page);
    }
  }

  Future<void> fetchMore(BuildContext context) async {
    if (!canLoadMore) return;
    _page += 1;
    await _fetch(
      page: _page,
      q: _activeQuery.isNotEmpty ? _activeQuery : null,
      categoryId: _activeQuery.isEmpty ? categoryId : null,
    );
  }

  Future<void> setQueryAndFetch(String q, BuildContext context) async {
    _activeQuery = q.trim();
    items.clear();
    _page = 1;
    _hasMore = true;
    await _fetch(page: _page, q: _activeQuery);
  }

  Future<void> _fetch({
    required int page,
    String? q,
    String? categoryId,
  }) async {
    isLoading.value = true;
    try {
      final params = <String, String>{"page": "$page", "limit": "20"};
      if ((q ?? "").isNotEmpty) params["q"] = q!;
      if ((categoryId ?? "").isNotEmpty) params["categoryId"] = categoryId!;

      final uri = Uri.parse(
        "$baseUrl/api/product/get",
      ).replace(queryParameters: params);
      final resp = await http.get(uri, headers: {"Accept": "application/json"});

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        if (body["success"] == true && body["data"] is List) {
          // build list
          List<Product> list = (body["data"] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e as Map))
              .map(Product.fromJson)
              .toList();

          if ((q ?? "").trim().isNotEmpty) {
            final kw = q!.trim().toLowerCase();
            bool matches(Product p) {
              final inTitle = p.title.toLowerCase().contains(kw);
              final inBrand = (p.brand ?? "").toLowerCase().contains(kw);
              final inSlug = p.slug.toLowerCase().contains(kw);
              final inTags = p.tags.any((t) => t.toLowerCase().contains(kw));
              final inAlt = p.images.any(
                (img) => (img.alt ?? "").toLowerCase().contains(kw),
              );
              return inTitle || inBrand || inSlug || inTags || inAlt;
            }

            list = list.where(matches).toList();
          }

          if (page == 1) {
            items.assignAll(list);
          } else {
            items.addAll(list);
          }

          final total =
              (body["pagination"]?["totalDocs"] as num?)?.toInt() ??
              items.length;
          _hasMore = items.length < total;
          error.value = "";
        } else {
          error.value = "Invalid response";
          _hasMore = false;
        }
      } else {
        error.value = "HTTP ${resp.statusCode}";
        _hasMore = false;
      }
    } catch (e) {
      error.value = e.toString();
      _hasMore = false;
    } finally {
      isLoading.value = false;
    }
  }
}
