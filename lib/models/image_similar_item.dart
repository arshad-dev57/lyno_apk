class ImageSimilarItem {
  final String id;
  final String title;
  final String? brand;
  final String? image;
  final num? sale;
  final num? mrp;
  final double score;
  final double colorSim;
  final double phashSim;

  ImageSimilarItem({
    required this.id,
    required this.title,
    this.brand,
    this.image,
    this.sale,
    this.mrp,
    required this.score,
    required this.colorSim,
    required this.phashSim,
  });

  factory ImageSimilarItem.fromJson(Map<String, dynamic> j) {
    final price = (j['price'] is Map) ? (j['price'] as Map) : null;
    return ImageSimilarItem(
      id: (j['_id'] ?? "").toString(),
      title: (j['title'] ?? "").toString(),
      brand: j['brand']?.toString(),
      image: j['image']?.toString(),
      sale: price?['sale'] as num?,
      mrp: price?['mrp'] as num?,
      score: (j['score'] is num) ? (j['score'] as num).toDouble() : 0,
      colorSim: (j['colorSim'] is num) ? (j['colorSim'] as num).toDouble() : 0,
      phashSim: (j['phashSim'] is num) ? (j['phashSim'] as num).toDouble() : 0,
    );
  }
}
