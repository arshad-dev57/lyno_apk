import 'dart:convert';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

import 'package:ecommerc_ui_kit/Services/agent_services.dart';
import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';

class VoiceAssistantController extends GetxController {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  final isListening = false.obs;
  final transcript = ''.obs;
  final isSpeaking = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initTts();
  }

  Future<void> _initTts() async {
    // Safe defaults
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.9); // 0.5–1.0 sounds natural
    await _tts.setPitch(1.0);

    // Optional: complete callbacks
    _tts.setCompletionHandler(() {
      isSpeaking.value = false;
    });
    _tts.setCancelHandler(() {
      isSpeaking.value = false;
    });
    _tts.setErrorHandler((msg) {
      isSpeaking.value = false;
      // print('TTS error: $msg');
    });
  }

  /// Detect language quickly (very lightweight heuristic)
  String _pickLanguage(String text) {
    // If contains Arabic/Urdu range chars => Urdu
    final hasUrdu = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    return hasUrdu ? 'ur-PK' : 'en-US';
  }

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) return;

    // Stop speech input while talking (avoid echo)
    if (isListening.value) {
      await _speech.stop();
      isListening.value = false;
    }

    // Stop previous TTS if any
    await _tts.stop();

    // Choose language dynamically
    final lang = _pickLanguage(text);
    try {
      await _tts.setLanguage(lang);
    } catch (_) {
      // Fallback to en-US if device doesn't have ur-PK voice installed
      await _tts.setLanguage('en-US');
    }

    isSpeaking.value = true;
    await _tts.speak(text);
    // onCompletion will flip isSpeaking to false
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
    isSpeaking.value = false;
  }

  Future<void> toggleListen() async {
    // If currently speaking, stop TTS and begin listening
    if (isSpeaking.value) {
      await stopSpeaking();
    }

    // Normal flow below
    final settings = Get.find<AiSettings>();
    if (!settings.aiEnabled.value) {
      final msg = "AI is off. Turn it on in Profile.";
      transcript.value = msg;
      await _speak(msg);
      return;
    }

    // START LISTENING
    if (!isListening.value) {
      final available = await _speech.initialize(
        onError: (err) => print("❌ Speech init error: $err"),
        onStatus: (status) async {
          // print("ℹ️ Speech status: $status");
          if (status == "done" || status == "notListening") {
            // Auto-stop and send to Agent
            if (isListening.value) {
              await _speech.stop();
              isListening.value = false;

              final text = transcript.value.trim();
              if (text.isNotEmpty) {
                final agent = Get.find<AgentService>();
                final reply = await agent.run(text);
                transcript.value = reply;
                await _speak(reply); // <-- SPEAK THE AI REPLY
              }
            }
          }
        },
      );

      if (!available) {
        final msg = "Mic not available.";
        transcript.value = msg;
        await _speak(msg);
        return;
      }

      // Ensure TTS is not speaking when we start mic
      await stopSpeaking();

      isListening.value = true;
      transcript.value = "";

      await _speech.listen(
        onResult: (r) {
          transcript.value = r.recognizedWords;
          // print("🗣️ Heard so far: ${r.recognizedWords}");
        },
        localeId: "ur_PK", // Urdu/Hinglish friendly
        listenMode: stt.ListenMode.dictation,
      );
    }
    // STOP LISTENING (manual)
    else {
      await _speech.stop();
      isListening.value = false;

      final text = transcript.value.trim();
      if (text.isNotEmpty) {
        final agent = Get.find<AgentService>();
        final reply = await agent.run(text);
        transcript.value = reply;
        await _speak(reply); // <-- SPEAK THE AI REPLY
      }
    }
  }

  @override
  void onClose() {
    _speech.stop();
    _tts.stop();
    super.onClose();
  }
}
