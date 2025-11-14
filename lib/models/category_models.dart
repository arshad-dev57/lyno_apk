class CategoryModel {
  final String id;
  final String title;
  final String slug;
  final String? image;
  final int? order;

  CategoryModel({
    required this.id,
    required this.title,
    required this.slug,
    this.image,
    this.order,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['_id']?.toString() ?? '',
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'],
      order: json['order'],
    );
  }
}

class CategoryGroupModel {
  final String id;
  final String title;
  final String slug;
  final String? heroImage;
  final int? order;
  final List<CategoryModel> categories;

  CategoryGroupModel({
    required this.id,
    required this.title,
    required this.slug,
    this.heroImage,
    this.order,
    required this.categories,
  });

  factory CategoryGroupModel.fromJson(Map<String, dynamic> json) {
    final List cats = (json['categories'] ?? []) as List;
    return CategoryGroupModel(
      id: json['_id']?.toString() ?? '',
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      heroImage: json['heroImage'],
      order: json['order'],
      categories: cats.map((e) => CategoryModel.fromJson(e)).toList(),
    );
  }
}
