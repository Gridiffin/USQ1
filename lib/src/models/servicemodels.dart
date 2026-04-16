class ServiceModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String priceType;
  final double price;
  final List<String> tags;
  final String imageUrl; // Renamed from imagePath
  final String providerId;
  final double rating;
  final DateTime createdAt;

  ServiceModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priceType,
    required this.price,
    required this.tags,
    required this.imageUrl,
    required this.providerId,
    required this.rating,
    required this.createdAt,
  });

  // Convert a JSON map to a ServiceModel instance
  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    final dynamic rawTags = json['tags'];
    final List<String> parsedTags = rawTags is List
        ? rawTags.map((tag) => tag.toString()).toList()
        : <String>[];

    return ServiceModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      priceType: (json['priceType'] ?? 'Fixed Price').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      tags: parsedTags,
      imageUrl: json['imageUrl'] ?? '', // Updated field
      providerId: (json['providerId'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  // Convert a ServiceModel instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'priceType': priceType,
      'price': price,
      'tags': tags,
      'imageUrl': imageUrl, // Updated field
      'providerId': providerId,
      'rating': rating,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
