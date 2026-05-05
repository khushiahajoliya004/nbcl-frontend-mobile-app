class Role {
  final String id;
  final String name;
  final String? description;
  final int approvalLevel;
  final bool canApprove;

  Role({
    required this.id,
    required this.name,
    this.description,
    this.approvalLevel = 0,
    this.canApprove = false,
  });

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      approvalLevel: json['approvalLevel'] ?? 0,
      canApprove: json['canApprove'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'approvalLevel': approvalLevel,
      'canApprove': canApprove,
    };
  }
}

class User {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final String roleId;
  final Role? role;

  User({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    required this.roleId,
    this.role,
  });

  bool get canApprove => role?.canApprove ?? false;
  int get approvalLevel => role?.approvalLevel ?? 0;
  String get roleName => role?.name ?? 'User';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'],
      roleId: json['roleId'] ?? '',
      role: json['role'] != null ? Role.fromJson(json['role']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'roleId': roleId,
      'role': role?.toJson(),
    };
  }
}

