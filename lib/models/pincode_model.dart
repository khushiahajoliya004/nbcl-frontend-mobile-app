class Pincode {
  final String id;
  final String pincode;
  final String district;
  final String state;
  final bool isActive;

  Pincode({
    required this.id,
    required this.pincode,
    required this.district,
    required this.state,
    required this.isActive,
  });

  factory Pincode.fromJson(Map<String, dynamic> json) {
    return Pincode(
      id: json['id'] ?? '',
      pincode: json['pincode'] ?? '',
      district: json['district'] ?? '',
      state: json['state'] ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pincode': pincode,
      'district': district,
      'state': state,
      'isActive': isActive,
    };
  }

  @override
  String toString() {
    return '$pincode - $district, $state';
  }
}
