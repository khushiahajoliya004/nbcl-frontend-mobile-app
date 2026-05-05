class Consignee {
  final String id;
  final String code;
  final String name;
  final String? address;
  final String city;
  final String state;
  final String? phone;
  final String? gstNumber;
  final bool isActive;

  Consignee({
    required this.id,
    required this.code,
    required this.name,
    this.address,
    required this.city,
    required this.state,
    this.phone,
    this.gstNumber,
    this.isActive = true,
  });

  factory Consignee.fromJson(Map<String, dynamic> json) {
    return Consignee(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      address: json['address'],
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      phone: json['phone'],
      gstNumber: json['gstNumber'],
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'address': address,
      'city': city,
      'state': state,
      'phone': phone,
      'gstNumber': gstNumber,
      'isActive': isActive,
    };
  }
}
