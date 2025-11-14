import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:ecommerc_ui_kit/Services/api_services.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class VisualSearchController extends GetxController {
  // camera
  CameraController? cameraCtrl;
  List<CameraDescription> _cameras = [];

  // ui state
  final isCameraReady = false.obs;
  final isCapturing = false.obs;
  final errorText = RxnString();
  final products = <Product>[].obs;

  // last captured image
  final lastPhotoPath = RxnString();

  // config
  final int embeddingDims = 512;
  final int resultLimit = 10;

  // ---- logging helper ----
  static const _tag = "[VisualSearch]";
  void log(String msg) => debugPrint("$_tag $msg");

  @override
  Future<void> onInit() async {
    super.onInit();
    log("onInit()");
    ever<bool>(isCameraReady, (v) => log("isCameraReady => $v"));
    ever<bool>(isCapturing, (v) => log("isCapturing => $v"));
    ever<List<Product>>(products, (v) => log("products.length => ${v.length}"));
    await _initCamera();
  }

  @override
  void onClose() {
    log("onClose() dispose camera");
    cameraCtrl?.dispose();
    super.onClose();
  }

  Future<void> _initCamera() async {
    try {
      log("_initCamera() start");
      _cameras = await availableCameras();
      log("cameras found: ${_cameras.length}");
      final back = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );
      log("using camera: ${back.name} (${back.lensDirection})");

      cameraCtrl = CameraController(
        back,
        ResolutionPreset.medium, // try .low if device is weak
        imageFormatGroup: ImageFormatGroup.jpeg,
        enableAudio: false,
      );
      await cameraCtrl!.initialize();
      log("camera initialized, previewSize: ${cameraCtrl!.value.previewSize}");
      isCameraReady.value = true;
    } catch (e) {
      errorText.value = "Camera init failed: $e";
      log("ERROR _initCamera(): $e");
    }
  }

  /// User pressed the button
  Future<void> captureAndSearch(BuildContext context) async {
    if (!(isCameraReady.value && (cameraCtrl?.value.isInitialized ?? false))) {
      log("capture blocked: camera not ready");
      return;
    }
    if (isCapturing.value) {
      log("capture blocked: already capturing");
      return;
    }

    isCapturing.value = true;
    errorText.value = null;

    final totalSw = Stopwatch()..start();
    try {
      // ---- 1) capture ----
      log(">>> capture started");
      final capSw = Stopwatch()..start();

      // reduce ImageReader buffer pressure
      await cameraCtrl!.pausePreview();
      final XFile snap = await cameraCtrl!.takePicture();
      await cameraCtrl!.resumePreview();

      capSw.stop();
      lastPhotoPath.value = snap.path;
      log("capture done in ${capSw.elapsedMilliseconds}ms, file: ${snap.path}");

      // ---- 2) read bytes + embedding ----
      final embSw = Stopwatch()..start();
      final bytes = await File(snap.path).readAsBytes();
      log(
        "image bytes: ${bytes.length} (~${(bytes.length / 1024).toStringAsFixed(1)} KB)",
      );
      final vector = await _computeEmbedding(bytes, dims: embeddingDims);
      embSw.stop();
      log(
        "embedding dims: ${vector.length} in ${embSw.elapsedMilliseconds}ms, sample: ${vector.take(5).toList()}",
      );

      // ---- 3) call backend ----
      final apiSw = Stopwatch()..start();
      log("POST api/search/visual (limit: $resultLimit)");
      final res = await ApiService.postRequest(
        context: context,
        endpoint: "api/search/visual",
        body: {
          "vector": vector,
          "limit": resultLimit,
          "filters": {"inStock": true},
        },
      );
      apiSw.stop();

      if (res == null) {
        log("POST returned null (network/timeout).");
        return;
      }
      log(
        "response: ${res.statusCode} in ${apiSw.elapsedMilliseconds}ms, bodyLen=${res.body.length}",
      );
      if (res.statusCode < 200 || res.statusCode >= 300) {
        ApiService.showServerErrorToast(context, res);
        log(
          "server error body (first 300): ${res.body.substring(0, res.body.length.clamp(0, 300))}",
        );
        return;
      }

      // ---- 4) parse & map ----
      final parseSw = Stopwatch()..start();
      final parsed = ApiService.safeDecode(res.body);
      final List data = (parsed["data"] as List?) ?? [];
      log("parsed data count: ${data.length}");
      final items = data
          .map(
            (m) => _mapSimilarDocToProduct((m as Map).cast<String, dynamic>()),
          )
          .toList();
      parseSw.stop();
      log(
        "mapped products: ${items.length} in ${parseSw.elapsedMilliseconds}ms",
      );

      products.assignAll(items);
    } catch (e, st) {
      errorText.value = "Scan failed: $e";
      log("ERROR captureAndSearch: $e\n$st");
    } finally {
      isCapturing.value = false;
      totalSw.stop();
      log("<<< capture flow done in ${totalSw.elapsedMilliseconds}ms");
    }
  }

  // map backend similar-result to your Product model
  Product _mapSimilarDocToProduct(Map<String, dynamic> j) {
    final priceMap = (j['price'] as Map?)?.cast<String, dynamic>() ?? const {};
    final thumb = j['thumb']?.toString();

    return Product(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      title: j['title']?.toString() ?? '',
      slug: j['slug']?.toString() ?? '',
      brand: j['brand']?.toString(),
      shortDescription: null,
      description: null,
      images: (thumb == null || thumb.isEmpty)
          ? <ProductImage>[]
          : <ProductImage>[
              ProductImage(url: thumb, alt: 'thumb', isPrimary: true),
            ],
      price: ProductPrice(
        mrp: (priceMap['mrp'] ?? priceMap['sale'] ?? 0) as num,
        sale: (priceMap['sale'] ?? priceMap['mrp'] ?? 0) as num,
        currency: (priceMap['currency'] ?? '\$').toString(),
        taxPercent: (priceMap['taxPercent'] ?? 0) as num,
        discountPercent: priceMap['discountPercent'] as num?,
      ),
      stockQty: (j['inStock'] == true) ? 1 : 0,
      inStock: j['inStock'] == true,
      tags: const <String>[],
    );
  }

  // -------- embedding stub (replace with real tflite later) --------
  Future<List<double>> _computeEmbedding(
    Uint8List imageBytes, {
    int dims = 512,
  }) async {
    final rnd = Random(_hashBytes(imageBytes));
    final v = List<double>.generate(dims, (_) => rnd.nextDouble());
    return _l2Normalize(v);
  }

  int _hashBytes(Uint8List b) {
    int h = 0;
    for (final x in b.take(4096)) {
      h = 0x1fffffff & (h + x);
      h = 0x1fffffff & (h + ((0x0007ffff & h) << 10));
      h ^= (h >> 6);
    }
    h = 0x1fffffff & (h + ((0x03ffffff & h) << 3));
    h ^= (h >> 11);
    h = 0x1fffffff & (h + ((0x00003fff & h) << 15));
    return h;
  }

  List<double> _l2Normalize(List<double> v) {
    double sumSq = 0;
    for (final x in v) sumSq += x * x;
    final norm = sumSq == 0 ? 1.0 : sqrt(sumSq);
    return v.map((x) => x / norm).toList();
  }
}
