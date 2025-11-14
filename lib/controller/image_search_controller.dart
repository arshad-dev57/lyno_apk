import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../models/image_similar_item.dart';

class ImageSearchController extends GetxController {
  final RxString baseUrl = "http://192.168.100.189:5000".obs;
  final RxBool isLoading = false.obs;
  final RxString error = "".obs;
  final RxList<ImageSimilarItem> results = <ImageSimilarItem>[].obs;

  final RxString lastImageUrl = "".obs;

  Future<void> searchByUrl(String imageUrl, {int topK = 12}) async {
    if (imageUrl.trim().isEmpty) {
      error.value = "Please paste an image URL";
      return;
    }
    isLoading.value = true;
    error.value = "";
    lastImageUrl.value = imageUrl;

    try {
      final uri = Uri.parse("${baseUrl.value}/api/search/image-similar");
      final res = await http.post(
        uri,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "imageUrl": imageUrl,
          "topK": topK,
          "candidateLimit": 500,
        }),
      );

      if (res.statusCode != 200) {
        error.value = "HTTP ${res.statusCode}: ${res.body}";
        results.clear();
        return;
      }

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (decoded["success"] != true) {
        error.value = (decoded["message"] ?? "Search failed").toString();
        results.clear();
        return;
      }

      final list = (decoded["data"] as List)
          .cast<Map<String, dynamic>>()
          .map(ImageSimilarItem.fromJson)
          .toList();

      results.assignAll(list);
    } catch (e) {
      error.value = e.toString();
      results.clear();
    } finally {
      isLoading.value = false;
    }
  }

  // Helper: base URL change (agar device/lan IP change ho)
  void setBaseUrl(String url) {
    baseUrl.value = url.trim().replaceAll(RegExp(r'/$'), '');
  }

  // Helper: retry last query
  Future<void> retry() async {
    if (lastImageUrl.value.isNotEmpty) {
      await searchByUrl(lastImageUrl.value);
    }
  }
}
