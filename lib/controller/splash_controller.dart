import 'dart:core';

import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/repository/screens/bottomnav/bottomnavscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/camera_screen.dart';
import 'package:get/get.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    init();
  }

  Future<void> gettoken() async {}
  Future<void> checkInternet() async {
    await ApiService.hasInternet(Get.context!);
  }

  Future<void> init() async {
    await checkInternet();
    await Future.delayed(const Duration(seconds: 3));
    Get.offAll(() => const BottomNavScreen());
  }
}
