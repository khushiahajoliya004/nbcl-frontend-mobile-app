class Distributor {
  final String id;
  final String code;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final bool isActive;
  final double? latitude;
  final double? longitude;
  final Category? category;

  Distributor({
    required this.id,
    required this.code,
    required this.name,
    this.email,
    this.phone,
    this.address,
    required this.isActive,
    this.latitude,
    this.longitude,
    this.category,
  });

  factory Distributor.fromJson(Map<String, dynamic> json) {
    return Distributor(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      email: json['email'],
      phone: json['phone'],
      address: json['address'],
      isActive: json['isActive'] ?? true,
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      category: json['category'] != null
          ? Category.fromJson(json['category'])
          : null,
    );
  }

  bool get hasLocation => latitude != null && longitude != null;

  Distributor copyWith({
    String? id,
    String? code,
    String? name,
    String? email,
    String? phone,
    String? address,
    bool? isActive,
    double? latitude,
    double? longitude,
    Category? category,
  }) {
    return Distributor(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      category: category ?? this.category,
    );
  }
}

class Category {
  final String id;
  final String name;
  final String? description;

  Category({
    required this.id,
    required this.name,
    this.description,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
    );
  }
}
