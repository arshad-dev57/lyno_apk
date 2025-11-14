import 'package:ecommerc_ui_kit/Services/agent_services.dart';
import 'package:ecommerc_ui_kit/controller/bottom_nav_controller.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/controller/favorite_controller.dart';
import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';
import 'package:ecommerc_ui_kit/controller/voice_assistant_controller.dart'; // 👈 add this
import 'package:get/get.dart';

class AppBindings implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => BottomNavController());
    Get.put(CartController());
    Get.put(FavoriteController());
    Get.lazyPut(() => AiSettings());
    Get.lazyPut(() => VoiceAssistantController()); // 👈 add this line
    Get.put(AgentService());
  }
}
