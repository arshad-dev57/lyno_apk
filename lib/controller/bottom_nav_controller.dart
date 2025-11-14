import 'package:ecommerc_ui_kit/repository/screens/QR_Screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';

import 'package:ecommerc_ui_kit/home_screen.dart';
import 'package:ecommerc_ui_kit/repository/screens/cart/cartscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/category/categoryscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/profile_screen.dart';

class BottomNavController extends GetxController {
  BottomNavController({int? initialIndex}) {
    currentIndex.value = initialIndex ?? 0;
  }

  final currentIndex = 0.obs;

  final List<Widget?> _pages = List<Widget?>.filled(5, null, growable: false);

  final CartController cartC = Get.find<CartController>();

  @override
  void onInit() {
    super.onInit();
    cartC.fetchCount();
  }

  void changeTab(int index) => currentIndex.value = index;
  void openCenter() => currentIndex.value = 4;

  Widget get currentPage {
    final i = currentIndex.value;
    _pages[i] ??= _createPage(i);
    return _pages[i]!;
  }

  Widget _createPage(int i) {
    switch (i) {
      case 0:
        return  HomeScreen();
      case 1:
        return CartScreen();
      case 2:
        return CategoryScreen();
      case 3:
        return  AccountPage();
      case 4:
        return  QrScanScreen();
      default:
        return  SizedBox.shrink();
    }
  }
}
