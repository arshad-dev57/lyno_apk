import 'dart:convert';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/repository/screens/bottomnav/bottomnavscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/login/loginscreen.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginAuthController extends GetxController {
  RxBool isLoading = false.obs;

  // helper: pull token from typical shapes
  String _extratname(dynamic decoded) {
    if (decoded == null) return '';
    if (decoded is Map && decoded['user'] != null) {
      return decoded['user']['name'].toString();
    }
    return '';
  }

  String _extractToken(dynamic decoded) {
    if (decoded == null) return '';

    if (decoded is Map && decoded['token'] != null) {
      return decoded['token'].toString();
    }

    if (decoded is Map && decoded['accessToken'] != null) {
      return decoded['accessToken'].toString();
    }

    if (decoded is Map &&
        decoded['data'] is Map &&
        decoded['data']['token'] != null) {
      return decoded['data']['token'].toString();
    }
    if (decoded is Map &&
        decoded['data'] is Map &&
        decoded['data']['token'] != null) {
      return decoded['data']['token'].toString();
    }

    return '';
  }

  Future<void> login(
    BuildContext context,
    String email,
    String password,
  ) async {
    if (email.isEmpty || password.isEmpty) {
      CustomToast.show(
        context: context,
        message: "Email / password required",
        color: Colors.orange,
      );
      return;
    }

    try {
      isLoading.value = true;

      // IMPORTANT: adjust depending on ApiService
      final response = await ApiService.postRequest(
        context: context,
        endpoint:
            "api/auth/login", // <- no leading slash IF postRequest does "$baseUrl/$endpoint"
        body: {"email": email, "password": password},
      );

      if (response == null) {
        CustomToast.show(
          context: context,
          message: "Server not reachable",
          color: Colors.redAccent,
        );
        return;
      }

      final status = response.statusCode;
      final rawBody = response.body;
      dynamic decoded;
      try {
        decoded = rawBody.isNotEmpty ? jsonDecode(rawBody) : {};
      } catch (_) {
        decoded = {};
      }

      if (status == 200 || status == 201) {
        final token = _extractToken(decoded);
        final name = _extratname(decoded);
        if (token.isEmpty) {
          CustomToast.show(
            context: context,
            message: "Login success but token missing",
            color: Colors.orange,
          );
          print("Login success but token missing. Body: $decoded");
          print("User Name: $name");
          return;
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        await prefs.setString('name', name);
        print("User Token: $token");
        print("User Name: $name");
        CustomToast.show(
          context: context,
          message: "Login successful ✅",
          color: Colors.green,
        );
        Get.offAll(() => const BottomNavScreen());
      } else if (status == 401) {
        final msg = (decoded is Map && decoded['message'] != null)
            ? decoded['message'].toString()
            : "Invalid credentials";
        CustomToast.show(
          context: context,
          message: msg,
          color: Colors.redAccent,
        );
        print("401 Error: $msg");
      } else {
        final msg = (decoded is Map && decoded['message'] != null)
            ? decoded['message'].toString()
            : "Login failed ($status)";
        CustomToast.show(
          context: context,
          message: msg,
          color: Colors.redAccent,
        );
        print("Login Error $status: $msg");
      }
    } catch (e) {
      CustomToast.show(
        context: context,
        message: "Error: ${e.toString()}",
        color: Colors.redAccent,
      );
      print("Exception in login: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register(
    BuildContext context,
    String name,
    String email,
    String password,
  ) async {
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      CustomToast.show(
        context: context,
        message: "All fields are required",
        color: Colors.orange,
      );
      return;
    }

    try {
      isLoading.value = true;

      // IMPORTANT: adjust depending on ApiService
      final response = await ApiService.postRequest(
        context: context,
        endpoint: "api/auth/register", // <- this matches Postman screenshot
        body: {"name": name, "email": email, "password": password},
      );

      if (response == null) {
        CustomToast.show(
          context: context,
          message: "Server not reachable",
          color: Colors.redAccent,
        );
        return;
      }

      final status = response.statusCode; // backend returns 201 Created ✅
      final rawBody = response.body;
      dynamic decoded;
      try {
        decoded = rawBody.isNotEmpty ? jsonDecode(rawBody) : {};
      } catch (_) {
        decoded = {};
      }

      if (status == 200 || status == 201) {
        final token = _extractToken(decoded);

        if (token.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', token);
          print("User Token: $token");
        } else {
          print("Register success but token missing. Body: $decoded");
        }

        CustomToast.show(
          context: context,
          message: "Account created 🎉",
          color: Colors.green,
        );

        // after register -> usually go to login screen
        Get.offAll(() => const LoginScreen());
      } else {
        final msg = (decoded is Map && decoded['message'] != null)
            ? decoded['message'].toString()
            : "Registration failed ($status)";
        CustomToast.show(
          context: context,
          message: msg,
          color: Colors.redAccent,
        );
        print("Register Error $status: $msg");
      }
    } catch (e) {
      CustomToast.show(
        context: context,
        message: "Error: ${e.toString()}",
        color: Colors.redAccent,
      );
      print("Exception in register: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
