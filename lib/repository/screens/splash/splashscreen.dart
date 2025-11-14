import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:ecommerc_ui_kit/controller/splash_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final SplashController splashController;

  @override
  void initState() {
    super.initState();

    splashController = Get.put(SplashController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      splashController.init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          "assets/images/lyno1.png",
          height: 200.h,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
