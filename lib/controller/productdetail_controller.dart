import 'package:get/get.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';

class ProductDetailController extends GetxController {
  final Product product;
  ProductDetailController(this.product);

  // gallery page index
  final currentImageIndex = 0.obs;

  // qty
  final qty = 1.obs;

  void setImageIndex(int i) {
    currentImageIndex.value = i;
  }

  void incQty(int maxQty) {
    if (qty.value < maxQty) {
      qty.value++;
    }
  }

  void decQty() {
    if (qty.value > 1) {
      qty.value--;
    }
  }

  void setQty(int v, int maxQty) {
    if (v < 1) v = 1;
    if (v > maxQty) v = maxQty;
    qty.value = v;
  }
}
