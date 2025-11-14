class Favorite {
  final bool ok;
  final List<FavoriteProduct> data;
  final int page;
  final int limit;
  final int total;

  Favorite({
    required this.ok,
    required this.data,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory Favorite.fromJson(Map<String, dynamic> json) {
    return Favorite(
      ok: json['ok'] ?? false,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((item) => FavoriteProduct.fromJson(item))
          .toList(),
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 20,
      total: json['total'] ?? 0,
    );
  }
}

class FavoriteProduct {
  final String id;
  final String title;
  final List<ProductImage> images;
  final ProductPrice price;
  final bool inStock;
  final num ratingAvg;
  final num ratingCount;
  final String slug;

  FavoriteProduct({
    required this.id,
    required this.title,
    required this.images,
    required this.price,
    required this.inStock,
    required this.ratingAvg,
    required this.ratingCount,
    required this.slug,
  });

  factory FavoriteProduct.fromJson(Map<String, dynamic> json) {
    return FavoriteProduct(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      images: (json['images'] as List<dynamic>? ?? [])
          .map((img) => ProductImage.fromJson(img))
          .toList(),
      price: ProductPrice.fromJson(json['price'] ?? {}),
      inStock: json['inStock'] ?? false,
      ratingAvg: json['ratingAvg'] ?? 0,
      ratingCount: json['ratingCount'] ?? 0,
      slug: json['slug'] ?? '',
    );
  }

  // Helper: primary image url (for UI)
  String get primaryImageUrl {
    if (images.isEmpty) return '';
    final primary = images.firstWhere(
      (img) => img.isPrimary == true,
      orElse: () => images.first,
    );
    return primary.url;
  }

  // Helper: sale price formatted
  String get displayPrice => "${price.currency} ${price.sale.toString()}";
}

class ProductImage {
  final String url;
  final String alt;
  final bool isPrimary;

  ProductImage({required this.url, required this.alt, required this.isPrimary});

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    return ProductImage(
      url: json['url'] ?? '',
      alt: json['alt'] ?? '',
      isPrimary: json['isPrimary'] ?? false,
    );
  }
}

class ProductPrice {
  final num mrp;
  final num sale;
  final String currency;
  final num taxPercent;
  final num discountPercent;

  ProductPrice({
    required this.mrp,
    required this.sale,
    required this.currency,
    required this.taxPercent,
    required this.discountPercent,
  });

  factory ProductPrice.fromJson(Map<String, dynamic> json) {
    return ProductPrice(
      mrp: json['mrp'] ?? 0,
      sale: json['sale'] ?? 0,
      currency: json['currency'] ?? '',
      taxPercent: json['taxPercent'] ?? 0,
      discountPercent: json['discountPercent'] ?? 0,
    );
  }
}
