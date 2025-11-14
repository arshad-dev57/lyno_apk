import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// OPTIONAL if you want to open URLs externally:
// import 'package:url_launcher/url_launcher_string.dart';

import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:ecommerc_ui_kit/repository/screens/product_detail.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    facing: CameraFacing.back,
    torchEnabled: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
  );

  bool _handledOne = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toastError(String msg) {
    if (!mounted) return;
    CustomToast.show(context: context, message: msg, color: Colors.redAccent);
  }

  Future<void> _resumeScanner() async {
    // helper: start scanning again + keep torch state
    try {
      await _controller.start();
    } catch (_) {
      // start() can throw if already started, ignore
    }

    // if torch was on before, turn it back on
    if (_torchOn) {
      try {
        await _controller.toggleTorch(); // toggleTorch flips state
        // after toggle, _torchOn should still be true logically,
        // but in case it got flipped, force it:
        _torchOn = true;
      } catch (_) {}
    }

    _handledOne = false;
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    // stop duplicate triggers
    if (_handledOne) return;

    final first = capture.barcodes.firstOrNull;
    final rawValue = first?.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    _handledOne = true;

    // pause scanner to avoid spamming
    try {
      await _controller.stop();
    } catch (_) {}

    print("QR RAW VALUE => $rawValue");

    // CASE A: URL
    if (rawValue.startsWith("http://") || rawValue.startsWith("https://")) {
      if (!mounted) return;

      // optional: open browser
      // await launchUrlString(rawValue);

      // feedback only
      Get.snackbar(
        "QR Scanned",
        "Opened link:\n$rawValue",
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );

      // we did NOT navigate anywhere, so we can just resume immediately
      await _resumeScanner();
      return;
    }

    // CASE B: Try parse as product JSON
    try {
      final decoded = jsonDecode(rawValue);

      if (decoded is! Map<String, dynamic>) {
        _toastError("Invalid QR data (not a product map)");
        // scanner ko resume karo warna freeze ho jayega
        await _resumeScanner();
        return;
      }

      print("QR PARSED MAP => $decoded");

      final product = Product.fromQrJson(decoded);

      if (product.title.isEmpty) {
        _toastError("QR missing product title");
        await _resumeScanner();
        return;
      }

      if (!mounted) return;

      // yahan hum product detail par ja rahe hain
      // IMPORTANT: wait for that screen to pop, THEN resume scanner
      await Get.to(() => ProductDetailScreen(product: product));

      if (!mounted) return;

      // user is back from detail screen -> resume camera
      await _resumeScanner();
    } catch (e) {
      _toastError("Failed to read QR content");
      await _resumeScanner();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan Product QR',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              // toggle torch, track state
              await _controller.toggleTorch();
              setState(() {
                _torchOn = !_torchOn;
              });
            },
            icon: Icon(
              _torchOn ? Icons.flashlight_on : Icons.flashlight_off,
              color: Colors.white,
            ),
          ),
          IconButton(
            onPressed: () {
              _controller.switchCamera();
              setState(() {
                // when switching camera we'll assume torch is off
                _torchOn = false;
              });
            },
            icon: const Icon(Icons.cameraswitch, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        children: [
          // live camera preview
          MobileScanner(controller: _controller, onDetect: _onDetect),

          // white focus frame
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),

          // helper text bottom
          Positioned(
            left: 16,
            right: 16,
            bottom: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Text(
                  "Align QR code inside the box",
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6),
                Text(
                  "We'll open the product automatically if it's valid",
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
