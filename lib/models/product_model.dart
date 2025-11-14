class ProductImage {
  final String url;
  final String? alt;
  final bool isPrimary;

  ProductImage({required this.url, this.alt, required this.isPrimary});

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    return ProductImage(
      url: json['url'] ?? '',
      alt: json['alt'],
      isPrimary: json['isPrimary'] == true,
    );
  }
}

class ProductPrice {
  final num mrp;
  final num sale;
  final String currency;
  final num taxPercent;
  final num? discountPercent;

  ProductPrice({
    required this.mrp,
    required this.sale,
    required this.currency,
    required this.taxPercent,
    this.discountPercent,
  });

  factory ProductPrice.fromJson(Map<String, dynamic> json) {
    return ProductPrice(
      mrp: json['mrp'] ?? 0,
      sale: json['sale'] ?? 0,
      currency: json['currency'] ?? '\$',
      taxPercent: json['taxPercent'] ?? 0,
      discountPercent: json['discountPercent'],
    );
  }
}

class Product {
  final String id;
  final String title;
  final String slug;
  final String? brand;
  final String? shortDescription;
  final String? description;
  final List<ProductImage> images;
  final ProductPrice price;
  final int stockQty;
  final bool inStock;
  final List<String> tags;

  Product({
    required this.id,
    required this.title,
    required this.slug,
    this.brand,
    this.shortDescription,
    this.description,
    required this.images,
    required this.price,
    required this.stockQty,
    required this.inStock,
    required this.tags,
  });

  String? get primaryImageUrl {
    if (images.isEmpty) return null;
    final pri = images.firstWhere(
      (e) => e.isPrimary,
      orElse: () => images.first,
    );
    return pri.url;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final imgs = (json['images'] as List?) ?? [];
    final stockQtyRaw = json['stockQty'] ?? 0;
    final stockQtyParsed = stockQtyRaw is int
        ? stockQtyRaw
        : int.tryParse('$stockQtyRaw') ?? 0;

    return Product(
      id: json['_id']?.toString() ?? '',
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      brand: json['brand'],
      shortDescription: json['shortDescription'],
      description: json['description'],
      images: imgs
          .map((e) => ProductImage.fromJson(e as Map<String, dynamic>))
          .toList(),
      price: ProductPrice.fromJson(
        (json['price'] ?? {}) as Map<String, dynamic>,
      ),
      stockQty: stockQtyParsed,
      inStock: json['inStock'] == true,
      tags: ((json['tags'] as List?) ?? []).map((e) => e.toString()).toList(),
    );
  }

  factory Product.fromQrJson(Map<String, dynamic> json) {
    if (json.containsKey('data') && json['data'] is Map) {
      json = json['data'] as Map<String, dynamic>;
    }

    final imgs = (json['images'] as List?) ?? [];
    final stockQtyRaw = json['stockQty'] ?? 0;
    final stockQtyParsed = stockQtyRaw is int
        ? stockQtyRaw
        : int.tryParse('$stockQtyRaw') ?? 0;

    final inferredInStock = json['inStock'] == null
        ? (stockQtyParsed > 0)
        : (json['inStock'] == true);

    final rawSlug =
        json['slug'] ??
        (json['title'] ?? '')
            .toString()
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'-+'), '-')
            .replaceAll(RegExp(r'^-|-$'), '');

    return Product(
      id: json['_id']?.toString() ?? '', // QR may not have _id, that's fine
      title: json['title'] ?? '',
      slug: rawSlug,
      brand: json['brand'],
      shortDescription: json['shortDescription'],
      description: json['description'],
      images: imgs
          .map((e) => ProductImage.fromJson(e as Map<String, dynamic>))
          .toList(),
      price: ProductPrice.fromJson(
        (json['price'] ?? {}) as Map<String, dynamic>,
      ),
      stockQty: stockQtyParsed,
      inStock: inferredInStock,
      tags: ((json['tags'] as List?) ?? []).map((e) => e.toString()).toList(),
    );
  }
}
