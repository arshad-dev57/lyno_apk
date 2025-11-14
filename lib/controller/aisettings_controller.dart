import 'package:get/get.dart';

class AiSettings extends GetxController {
  final aiEnabled = false.obs; // toggle from Profile
  final voiceEnabled = true.obs; // future: voice off/on
  final safeConfirm = true.obs; // always ask before purchase

  void toggle() => aiEnabled.toggle();
}
