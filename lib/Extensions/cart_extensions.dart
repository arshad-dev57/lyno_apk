import 'package:ecommerc_ui_kit/models/cart_model.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';

extension CartItemX on CartItem {
  /// Returns a full Product for ProductDetailScreen.
  ///
  /// - If backend already sent full product (productFull) we use it directly.
  /// - Otherwise we build a "stub" Product from the snapshot data in the cart.
  Product asProductOrStub() {
    // 1) Best case: backend already attached a full product snapshot
    if (productFull != null) {
      return productFull!;
    }

    // 2) Fallback: build a minimal Product out of cart snapshot
    final generatedSlug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');

    // build images list for Product model
    final imgs = (image != null && image!.isNotEmpty)
        ? <ProductImage>[ProductImage(url: image!, alt: name, isPrimary: true)]
        : <ProductImage>[];

    return Product(
      id: id,
      title: name,
      slug: generatedSlug,
      brand: null,
      shortDescription: null,
      description: null,
      images: imgs,
      price: ProductPrice(
        mrp: priceMrp, // original MRP snapshot if we have it
        sale: price, // price you're actually charging
        currency: currency, // comes from the cart item
        taxPercent: 0, // cart item doesn't carry per-item tax info
        discountPercent: null,
      ),
      stockQty: quantity, // at least we know user qty; treat as available
      inStock: true, // if it's in the cart we assume it's buyable
      tags: const [],
    );
  }
}
