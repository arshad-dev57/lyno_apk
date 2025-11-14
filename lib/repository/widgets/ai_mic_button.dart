import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';
import 'package:ecommerc_ui_kit/controller/voice_assistant_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AiMicButton extends StatelessWidget {
  const AiMicButton({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<AiSettings>();
    final voice = Get.find<VoiceAssistantController>();

    return Obx(() {
      if (!settings.aiEnabled.value) return const SizedBox.shrink();
      return FloatingActionButton(
        heroTag: 'ai-mic',
        backgroundColor: Colors.black87,
        onPressed: () => voice.toggleListen(),
        child: Obx(
          () => Icon(
            voice.isListening.value ? Icons.stop : Icons.mic_none,
            color: Colors.white,
          ),
        ),
      );
    });
  }
}
