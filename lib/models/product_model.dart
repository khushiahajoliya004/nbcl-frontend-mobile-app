class Product {
  final String id;
  final String code;
  final String name;
  final String unit;
  final String? packingType;
  final double? packingSize;
  final double basePrice;
  final bool isActive;
  final List<String> images;
  final Group? group;
  final Segment? segment;
  final List<Map<String, dynamic>> packingSizes;

  Product({
    required this.id,
    required this.code,
    required this.name,
    required this.unit,
    this.packingType,
    this.packingSize,
    required this.basePrice,
    required this.isActive,
    this.images = const [],
    this.group,
    this.segment,
    this.packingSizes = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      unit: json['unit'] ?? 'PCS',
      packingType: json['packingType'],
      packingSize: double.tryParse(json['packingSize']?.toString() ?? ''),
      basePrice: double.tryParse(json['basePrice']?.toString() ?? '0') ?? 0,
      isActive: json['isActive'] ?? true,
      images: json['images'] != null 
          ? List<String>.from(json['images']) 
          : [],
      group: json['group'] != null ? Group.fromJson(json['group']) : null,
      segment: json['segment'] != null ? Segment.fromJson(json['segment']) : null,
      packingSizes: json['packingSizes'] != null
          ? List<Map<String, dynamic>>.from(json['packingSizes'])
          : [],
    );
  }

  String? get primaryImage => images.isNotEmpty ? images.first : null;
  
  // Get display packing like "1 Bag (25 Kg)" or "25 Kg" or just "Kg"
  String get packingDisplay {
    if (packingSize != null && packingSize! > 0) {
      final sizeStr = packingSize! % 1 == 0 ? packingSize!.toInt().toString() : packingSize.toString();
      if (packingType != null && packingType!.isNotEmpty) {
        return '1 $packingType ($sizeStr $unit)';
      }
      return '$sizeStr $unit';
    }
    return unit;
  }
}

class Group {
  final String id;
  final String name;
  final String? code;

  Group({required this.id, required this.name, this.code});

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      code: json['code'],
    );
  }
}

class Segment {
  final String id;
  final String name;
  final String? code;

  Segment({required this.id, required this.name, this.code});

  factory Segment.fromJson(Map<String, dynamic> json) {
    return Segment(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      code: json['code'],
    );
  }
}

class RateSheetProduct {
  final String id;
  final String productId;
  final Product product;
  final double basePrice;
  final List<CategoryPrice> prices;

  RateSheetProduct({
    required this.id,
    required this.productId,
    required this.product,
    required this.basePrice,
    required this.prices,
  });

  factory RateSheetProduct.fromJson(Map<String, dynamic> json) {
    return RateSheetProduct(
      id: json['id'] ?? '',
      productId: json['productId'] ?? '',
      product: Product.fromJson(json['product'] ?? {}),
      basePrice: double.tryParse(json['basePrice']?.toString() ?? '0') ?? 0,
      prices: (json['prices'] as List<dynamic>?)
              ?.map((p) => CategoryPrice.fromJson(p))
              .toList() ??
          [],
    );
  }

  // Get price for a specific category — API already resolves fallback
  double getPriceForCategory(String categoryId) {
    final p = prices.firstWhere(
      (p) => p.categoryId == categoryId,
      orElse: () => CategoryPrice(id: '', categoryId: '', price: 0),
    );
    return p.price;
  }

  // Get GST percent for a specific category
  double getGstPercentForCategory(String categoryId) {
    final p = prices.firstWhere(
      (p) => p.categoryId == categoryId,
      orElse: () => CategoryPrice(id: '', categoryId: '', price: 0),
    );
    return p.gstPercent;
  }

  // Get price with GST for a specific category
  double getPriceWithGstForCategory(String categoryId) {
    final p = prices.firstWhere(
      (p) => p.categoryId == categoryId,
      orElse: () => CategoryPrice(id: '', categoryId: '', price: 0),
    );
    return p.priceWithGst;
  }

  // Get primary image from product
  String? get primaryImage => product.primaryImage;
  
  // Get all images from product
  List<String> get images => product.images;
}

class CategoryPrice {
  final String id;
  final String categoryId;
  final double price;
  final double gstPercent;
  final double gstAmount;
  final double priceWithGst;
  final Category? category;

  CategoryPrice({
    required this.id,
    required this.categoryId,
    required this.price,
    this.gstPercent = 0,
    this.gstAmount = 0,
    this.priceWithGst = 0,
    this.category,
  });

  factory CategoryPrice.fromJson(Map<String, dynamic> json) {
    return CategoryPrice(
      id: json['id'] ?? '',
      categoryId: json['categoryId'] ?? '',
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      gstPercent: double.tryParse(json['gstPercent']?.toString() ?? '0') ?? 0,
      gstAmount: double.tryParse(json['gstAmount']?.toString() ?? '0') ?? 0,
      priceWithGst: double.tryParse(json['priceWithGst']?.toString() ?? '0') ?? 0,
      category: json['category'] != null ? Category.fromJson(json['category']) : null,
    );
  }
}

class Category {
  final String id;
  final String code;
  final String name;
  final String? description;
  final double? discountPercentage;

  Category({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    this.discountPercentage,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      discountPercentage: double.tryParse(json['discountPercentage']?.toString() ?? '0'),
    );
  }
}
