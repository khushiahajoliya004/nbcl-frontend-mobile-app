class SalesVisit {
  final String id;
  final String salesmanId;
  final String salesmanName;
  final String salesmanCode;
  final String distributorId;
  final String distributorName;
  final String distributorCode;
  final String? location;
  final DateTime visitDate;
  final String? visitTime;
  final String activityType;
  final String status;
  final String approvalStatus;
  final String? approvedBy;
  final String? approverName;
  final DateTime? approvedAt;
  final String? approvalRemarks;
  final String? comments;
  final String? result;
  final String? orderId;
  final String? orderNo;
  final double? orderAmount;
  final DateTime createdAt;

  SalesVisit({
    required this.id,
    required this.salesmanId,
    required this.salesmanName,
    required this.salesmanCode,
    required this.distributorId,
    required this.distributorName,
    required this.distributorCode,
    this.location,
    required this.visitDate,
    this.visitTime,
    required this.activityType,
    required this.status,
    this.approvalStatus = 'Pending',
    this.approvedBy,
    this.approverName,
    this.approvedAt,
    this.approvalRemarks,
    this.comments,
    this.result,
    this.orderId,
    this.orderNo,
    this.orderAmount,
    required this.createdAt,
  });

  factory SalesVisit.fromJson(Map<String, dynamic> json) {
    return SalesVisit(
      id: json['id'] ?? '',
      salesmanId: json['salesmanId'] ?? '',
      salesmanName: json['salesmanName'] ?? 'Unknown',
      salesmanCode: json['salesmanCode'] ?? '',
      distributorId: json['distributorId'] ?? '',
      distributorName: json['distributorName'] ?? 'Unknown',
      distributorCode: json['distributorCode'] ?? '',
      location: json['location'],
      visitDate: json['visitDate'] != null
          ? DateTime.parse(json['visitDate'])
          : DateTime.now(),
      visitTime: json['visitTime'],
      activityType: json['activityType'] ?? 'Order',
      status: json['status'] ?? 'Planned',
      approvalStatus: json['approvalStatus'] ?? 'Pending',
      approvedBy: json['approvedBy'],
      approverName: json['approverName'],
      approvedAt: json['approvedAt'] != null
          ? DateTime.parse(json['approvedAt'])
          : null,
      approvalRemarks: json['approvalRemarks'],
      comments: json['comments'],
      result: json['result'],
      orderId: json['orderId'],
      orderNo: json['orderNo'],
      orderAmount: json['orderAmount'] != null
          ? double.tryParse(json['orderAmount'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'salesmanId': salesmanId,
      'distributorId': distributorId,
      'location': location,
      'visitDate': visitDate.toIso8601String().split('T')[0],
      'visitTime': visitTime,
      'activityType': activityType,
      'comments': comments,
    };
  }

  // Check if visit can be started - approval not required anymore
  bool get canStart => status == 'Planned';
  
  // Check if visit can be completed
  bool get canComplete => status == 'In Progress';

  // Check if order can be created from this visit
  bool get canCreateOrder => status == 'In Progress' && orderId == null;

  // Format amount to K/L format
  String get formattedAmount {
    if (orderAmount == null) return '';
    if (orderAmount! >= 100000) {
      return '₹${(orderAmount! / 100000).toStringAsFixed(1)}L';
    } else if (orderAmount! >= 1000) {
      return '₹${(orderAmount! / 1000).toStringAsFixed(0)}K';
    }
    return '₹${orderAmount!.toStringAsFixed(0)}';
  }
}

class SalesPlanningStats {
  final int totalVisits;
  final int plannedVisits;
  final int inProgressVisits;
  final int completedVisits;
  final int ordersCreated;
  final int pendingApproval;

  SalesPlanningStats({
    required this.totalVisits,
    required this.plannedVisits,
    required this.inProgressVisits,
    required this.completedVisits,
    required this.ordersCreated,
    this.pendingApproval = 0,
  });

  factory SalesPlanningStats.fromJson(Map<String, dynamic> json) {
    return SalesPlanningStats(
      totalVisits: json['totalVisits'] ?? 0,
      plannedVisits: json['plannedVisits'] ?? 0,
      inProgressVisits: json['inProgressVisits'] ?? 0,
      completedVisits: json['completedVisits'] ?? 0,
      ordersCreated: json['ordersCreated'] ?? 0,
      pendingApproval: json['pendingApproval'] ?? 0,
    );
  }
}

class Salesman {
  final String id;
  final String name;
  final String email;
  final String role;

  Salesman({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory Salesman.fromJson(Map<String, dynamic> json) {
    return Salesman(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
    );
  }
}


// Order item for visit details
class VisitOrderItem {
  final String productName;
  final int quantity;
  final double rate;
  final double amount;

  VisitOrderItem({
    required this.productName,
    required this.quantity,
    required this.rate,
    required this.amount,
  });

  factory VisitOrderItem.fromJson(Map<String, dynamic> json) {
    return VisitOrderItem(
      productName: json['productName'] ?? '',
      quantity: json['quantity'] ?? 0,
      rate: double.tryParse(json['rate']?.toString() ?? '0') ?? 0,
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
    );
  }
}

// Detailed visit info with order details
class SalesVisitDetails {
  final String id;
  final String salesmanId;
  final String salesmanName;
  final String salesmanEmail;
  final String distributorId;
  final String distributorName;
  final String distributorCode;
  final String distributorAddress;
  final String? location;
  final DateTime visitDate;
  final String? visitTime;
  final String activityType;
  final String status;
  final String approvalStatus;
  final String? approverName;
  final DateTime? approvedAt;
  final String? approvalRemarks;
  final String? comments;
  final String? result;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final double? latitude;
  final double? longitude;
  // Order details
  final String? orderId;
  final String? orderNo;
  final double? orderAmount;
  final String? orderStatus;
  final List<VisitOrderItem> orderItems;
  final DateTime createdAt;

  SalesVisitDetails({
    required this.id,
    required this.salesmanId,
    required this.salesmanName,
    required this.salesmanEmail,
    required this.distributorId,
    required this.distributorName,
    required this.distributorCode,
    required this.distributorAddress,
    this.location,
    required this.visitDate,
    this.visitTime,
    required this.activityType,
    required this.status,
    required this.approvalStatus,
    this.approverName,
    this.approvedAt,
    this.approvalRemarks,
    this.comments,
    this.result,
    this.checkInTime,
    this.checkOutTime,
    this.latitude,
    this.longitude,
    this.orderId,
    this.orderNo,
    this.orderAmount,
    this.orderStatus,
    required this.orderItems,
    required this.createdAt,
  });

  factory SalesVisitDetails.fromJson(Map<String, dynamic> json) {
    return SalesVisitDetails(
      id: json['id'] ?? '',
      salesmanId: json['salesmanId'] ?? '',
      salesmanName: json['salesmanName'] ?? 'Unknown',
      salesmanEmail: json['salesmanEmail'] ?? '',
      distributorId: json['distributorId'] ?? '',
      distributorName: json['distributorName'] ?? 'Unknown',
      distributorCode: json['distributorCode'] ?? '',
      distributorAddress: json['distributorAddress'] ?? '',
      location: json['location'],
      visitDate: json['visitDate'] != null
          ? DateTime.parse(json['visitDate'])
          : DateTime.now(),
      visitTime: json['visitTime'],
      activityType: json['activityType'] ?? 'Order',
      status: json['status'] ?? 'Planned',
      approvalStatus: json['approvalStatus'] ?? 'Pending',
      approverName: json['approverName'],
      approvedAt: json['approvedAt'] != null
          ? DateTime.parse(json['approvedAt'])
          : null,
      approvalRemarks: json['approvalRemarks'],
      comments: json['comments'],
      result: json['result'],
      checkInTime: json['checkInTime'] != null
          ? DateTime.parse(json['checkInTime'])
          : null,
      checkOutTime: json['checkOutTime'] != null
          ? DateTime.parse(json['checkOutTime'])
          : null,
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      orderId: json['orderId'],
      orderNo: json['orderNo'],
      orderAmount: json['orderAmount'] != null
          ? double.tryParse(json['orderAmount'].toString())
          : null,
      orderStatus: json['orderStatus'],
      orderItems: json['orderItems'] != null
          ? (json['orderItems'] as List)
              .map((item) => VisitOrderItem.fromJson(item))
              .toList()
          : [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  // Format amount to K/L format
  String get formattedAmount {
    if (orderAmount == null) return '';
    if (orderAmount! >= 100000) {
      return '₹${(orderAmount! / 100000).toStringAsFixed(1)}L';
    } else if (orderAmount! >= 1000) {
      return '₹${(orderAmount! / 1000).toStringAsFixed(0)}K';
    }
    return '₹${orderAmount!.toStringAsFixed(0)}';
  }

  bool get hasOrder => orderId != null && orderId!.isNotEmpty;
}
