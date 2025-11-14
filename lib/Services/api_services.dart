import 'dart:convert';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';

class ApiService {
  // static const String baseUrl = "https://lyno-shopping.vercel.app";
  static const String baseUrl = "http://192.168.100.189:5000";

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
  };

  static Future<bool> hasInternet(BuildContext context) async {
    final result = await Connectivity().checkConnectivity();

    late final List<ConnectivityResult> list;
    list = result;

    final online = list.any(
      (r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn ||
          r == ConnectivityResult.bluetooth ||
          r == ConnectivityResult.other,
    );

    if (!online) {
      // no network at all (airplane mode etc.)
      CustomToast.show(
        context: context,
        message: "No internet connection",
        color: Colors.redAccent,
      );
      return false;
    }

    return true;
  }

  static Uri _buildUri(String endpoint, [Map<String, dynamic>? query]) {
    final uri = Uri.parse("$baseUrl/$endpoint");
    if (query == null || query.isEmpty) return uri;
    final qp = query.map((k, v) => MapEntry(k, v?.toString()));
    return uri.replace(queryParameters: qp);
  }

  // ---------------- GET ----------------
  static Future<http.Response?> getRequest({
    required BuildContext context,
    required String endpoint,
    Map<String, dynamic>? query,
  }) async {
    // check network before hitting server
    if (!await hasInternet(context)) return null;

    final url = _buildUri(endpoint, query);
    try {
      final response = await http.get(url, headers: _headers);
      // .timeout(const Duration(seconds: 15)
      // );
      return response;
    }
    //  on TimeoutException {
    //   CustomToast.show(
    //     context: context,
    //     message: "Request timed out",
    //     color: Colors.orange,
    //   );
    //   return null;
    // }
    catch (e) {
      CustomToast.show(
        context: context,
        message: "Server connection failed",
        color: Colors.orange,
      );
      return null;
    }
  }

  // ---------------- POST ----------------
  static Future<http.Response?> postRequest({
    required BuildContext context,
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    // check network before hitting server
    if (!await hasInternet(context)) return null;

    final url = _buildUri(endpoint);
    try {
      final response = await http
          .post(url, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return response;
    } on TimeoutException {
      CustomToast.show(
        context: context,
        message: "Request timed out",
        color: Colors.orange,
      );
      return null;
    } catch (e) {
      // use the same context instead of Get.context!, to avoid null crashes
      CustomToast.show(
        context: context,
        message: "Server connection failed",
        color: Colors.orange,
      );
      return null;
    }
  }

  // inside ApiService

  static Map<String, dynamic> safeDecode(String body) {
    try {
      final d = jsonDecode(body);
      if (d is Map<String, dynamic>) return d;
      return {"data": d};
    } catch (_) {
      return {"data": []};
    }
  }

  static void showServerErrorToast(BuildContext context, http.Response res) {
    CustomToast.show(
      context: context,
      message: "Server error ${res.statusCode}",
      color: Colors.orange,
    );
  }
}
