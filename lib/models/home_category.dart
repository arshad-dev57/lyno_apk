import 'dart:convert';

class HomeCategory {
  final String id;
  final String title;
  final String group; // group id
  final String image;
  final int order;
  final bool isActive;
  final String? parent; // null in your sample
  final String slug;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HomeCategory({
    required this.id,
    required this.title,
    required this.group,
    required this.image,
    required this.order,
    required this.isActive,
    required this.parent,
    required this.slug,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HomeCategory.fromMap(Map<String, dynamic> map) {
    return HomeCategory(
      id: map['_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      group: map['group']?.toString() ?? '',
      image: map['image']?.toString() ?? '',
      order: (map['order'] is num) ? (map['order'] as num).toInt() : 0,
      isActive: map['isActive'] == true,
      parent: map['parent']?.toString(),
      slug: map['slug']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() => {
    '_id': id,
    'title': title,
    'group': group,
    'image': image,
    'order': order,
    'isActive': isActive,
    'parent': parent,
    'slug': slug,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  static List<HomeCategory> listFromData(dynamic data) {
    if (data is List) {
      return data
          .map((e) => HomeCategory.fromMap(e as Map<String, dynamic>))
          .toList();
    }
    // if whole json string is passed
    if (data is String) {
      final decoded = jsonDecode(data);
      final list = (decoded is Map && decoded['data'] is List)
          ? decoded['data']
          : decoded;
      return (list as List).map((e) => HomeCategory.fromMap(e)).toList();
    }
    return const <HomeCategory>[];
  }
}
