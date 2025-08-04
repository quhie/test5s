class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String image;
  final Rating? rating;

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    this.rating,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      title: json['title'],
      price: json['price'] is int
          ? (json['price'] as int).toDouble()
          : json['price'] is String
              ? double.parse(json['price'])
              : json['price'],
      description: json['description'],
      category: json['category'],
      image: json['image'] ?? json['thumbnail'] ?? '',
      rating: json['rating'] != null
          ? Rating.fromJson(json['rating'])
          : null,
    );
  }
}

class Rating {
  final double rate;
  final int count;

  Rating({
    required this.rate,
    required this.count,
  });

  factory Rating.fromJson(Map<String, dynamic> json) {
    return Rating(
      rate: json['rate'] is int
          ? (json['rate'] as int).toDouble()
          : json['rate'],
      count: json['count'],
    );
  }
}