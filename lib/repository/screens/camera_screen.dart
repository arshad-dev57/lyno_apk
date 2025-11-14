import 'package:camera/camera.dart';
import 'package:ecommerc_ui_kit/controller/visual_search_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class VisualSearchScreen extends StatelessWidget {
  const VisualSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(VisualSearchController());
    debugPrint('[VS] VisualSearchScreen build');

    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        if (c.errorText.value != null) {
          debugPrint('[VS] UI error: ${c.errorText.value}');
          return Center(
            child: Text(
              c.errorText.value!,
              style: const TextStyle(color: Colors.redAccent),
            ),
          );
        }
        if (!c.isCameraReady.value || c.cameraCtrl == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return Stack(
          children: [
            Positioned.fill(child: CameraPreview(c.cameraCtrl!)),

            // results strip
            Positioned(
              left: 0,
              right: 0,
              bottom: 96,
              child: SizedBox(
                height: 140,
                child: Obx(() {
                  final items = c.products;
                  debugPrint('[VS] render results: ${items.length}');
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'Capture a photo to find similar products',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final p = items[i];
                      return Container(
                        width: 220,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            AspectRatio(
                              aspectRatio: 1,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: p.primaryImageUrl == null
                                    ? Container(color: Colors.grey.shade300)
                                    : Image.network(
                                        p.primaryImageUrl!,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.brand ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "${p.price.currency}${p.price.sale}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }),
              ),
            ),

            // capture button
            Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: Center(
                child: Obx(
                  () => ElevatedButton(
                    onPressed: c.isCapturing.value
                        ? null
                        : () {
                            debugPrint('[VS] Capture button pressed');
                            c.captureAndSearch(context);
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (c.isCapturing.value) ...[
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                        ],
                        const Icon(Icons.camera_alt_outlined),
                        const SizedBox(width: 8),
                        Text(
                          c.isCapturing.value
                              ? "Scanning..."
                              : "Capture & Find",
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
