import 'package:equatable/equatable.dart';

class Product extends Equatable {
  @override
  List<Object?> get props => [
    id,
    title,
    price,
    description,
    category,
    imageUrl,
    rating,
    reviewCount,
  ];
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String imageUrl;
  final List<String> photos;
  final double rating;
  final int reviewCount;

  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.imageUrl,
    this.photos = const [],
    required this.rating,
    required this.reviewCount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final ratingData = json['rating'];
    final details = ratingData is Map ? ratingData : const {};
    return Product(
      id: _number(json['id']).toInt(),
      title: _text(json['title'], 'Untitled product'),
      // num accepts both integer and decimal prices without a cast error.
      price: _number(json['price']).toDouble(),
      description: _text(json['description'], 'No description available.'),
      category: _text(json['category'], 'Uncategorized'),
      imageUrl: _text(json['thumbnail'] ?? json['image'], ''),
      photos: json['images'] is List
          ? (json['images'] as List)
                .whereType<String>()
                .where((url) => Uri.tryParse(url)?.scheme == 'https')
                .toList()
          : const [],
      rating: _number(ratingData is num ? ratingData : details['rate'])
          .toDouble()
          .clamp(0.0, 5.0)
          .toDouble(),
      reviewCount: json['reviews'] is List
          ? (json['reviews'] as List).length
          : _number(details['count']).toInt(),
    );
  }

  static num _number(dynamic value) {
    final parsed = value is num ? value : num.tryParse('$value');
    return parsed != null && parsed.isFinite && parsed >= 0 ? parsed : 0;
  }

  static String _text(dynamic value, String fallback) {
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'description': description,
    'category': category,
    'image': imageUrl,
    'images': photos,
    'rating': {'rate': rating, 'count': reviewCount},
  };

  String get heroTag => 'product_image_$id';
  String get deepLink => 'narxoz://store/product/$id';
}

class CartItem extends Equatable {
  @override
  List<Object?> get props => [product, quantity];
  final Product product;
  final int quantity;
  const CartItem({required this.product, this.quantity = 1});
  double get total => product.price * quantity;
}

// Keep the API's USD prices. No fictitious KZT conversion.
String money(num value) => '\$${value.toStringAsFixed(2)}';
