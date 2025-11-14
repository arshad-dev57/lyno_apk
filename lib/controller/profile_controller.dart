import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/profile_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfileController extends GetxController {
  final isLoading = false.obs;
  final isUnauthorized = false.obs;
  final error = ''.obs;

  final profile = Rxn<ProfileModel>();

  static const String endpoint = '/api/auth/me';
  static const String logoutEndpoint = '/api/auth/logout';

  @override
  void onInit() {
    super.onInit();
    fetchProfile(Get.context!);
  }

  Future<String> _getToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token') ?? '';
  }

  Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  /// Fetch logged-in user's profile
  Future<void> fetchProfile(BuildContext context) async {
    isLoading.value = true;
    isUnauthorized.value = false;
    error.value = '';

    try {
      final token = await _getToken();

      // not logged in case
      if (token.isEmpty) {
        isUnauthorized.value = true;
        profile.value = null;
        return;
      }

      // internet check using ApiService
      final internetOk = await ApiService.hasInternet(context);
      if (!internetOk) {
        error.value = 'No internet connection';
        return;
      }

      // call API
      final uri = Uri.parse('${ApiService.baseUrl}$endpoint');
      final res = await http.get(uri, headers: _headers(token));

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map && body['ok'] == true && body['user'] != null) {
          profile.value = ProfileModel.fromJson(body['user']);
        } else {
          error.value = body['message']?.toString() ?? 'Invalid response';
        }
      } else if (res.statusCode == 401) {
        isUnauthorized.value = true;
        profile.value = null;
      } else {
        error.value = 'Failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout(BuildContext context) async {
    try {
      isLoading.value = true;

      // internet check before hitting logout
      final internetOk = await ApiService.hasInternet(context);
      if (!internetOk) {
        error.value = 'No internet connection';
        return;
      }

      final token = await _getToken();
      final uri = Uri.parse('${ApiService.baseUrl}$logoutEndpoint');

      final res = await http.post(uri, headers: _headers(token));

      if (res.statusCode == 200) {
        // remove token locally
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('token');

        // reset state
        profile.value = null;
        isUnauthorized.value = true;
        error.value = '';

        // (optional) refreshProfile after logout to reflect unauthorized UI
        fetchProfile(context);
      } else {
        error.value = 'Logout failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}
