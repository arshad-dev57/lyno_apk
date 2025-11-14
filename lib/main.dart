import 'package:ecommerc_ui_kit/app_bindings.dart';
import 'package:ecommerc_ui_kit/repository/screens/splash/splashscreen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, __) {
        return GetMaterialApp(
          title: 'LYNO',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'DMSans',
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
            useMaterial3: false,
          ),
          initialBinding: AppBindings(),
          home: const SplashScreen(),
        );
      },
    );
  }
}
