class ApprovalHistoryItem {
  final String id;
  final String fromStatus;
  final String toStatus;
  final String fromStatusDisplay;
  final String toStatusDisplay;
  final int approvalLevel;
  final String action;
  final String actionBy;
  final String actionByRole;
  final String? remarks;
  final double? creditLimit;
  final double? ureaConsumption;
  final DateTime createdAt;

  ApprovalHistoryItem({
    required this.id,
    required this.fromStatus,
    required this.toStatus,
    required this.fromStatusDisplay,
    required this.toStatusDisplay,
    required this.approvalLevel,
    required this.action,
    required this.actionBy,
    required this.actionByRole,
    this.remarks,
    this.creditLimit,
    this.ureaConsumption,
    required this.createdAt,
  });

  factory ApprovalHistoryItem.fromJson(Map<String, dynamic> json) {
    return ApprovalHistoryItem(
      id: json['id'] ?? '',
      fromStatus: json['fromStatus'] ?? '',
      toStatus: json['toStatus'] ?? '',
      fromStatusDisplay: json['fromStatusDisplay'] ?? '',
      toStatusDisplay: json['toStatusDisplay'] ?? '',
      approvalLevel: json['approvalLevel'] ?? 0,
      action: json['action'] ?? '',
      actionBy: json['actionBy'] ?? '',
      actionByRole: json['actionByRole'] ?? '',
      remarks: json['remarks'],
      creditLimit: json['creditLimit'] != null
          ? double.tryParse(json['creditLimit'].toString())
          : null,
      ureaConsumption: json['ureaConsumption'] != null
          ? double.tryParse(json['ureaConsumption'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}

class ApprovalChainStep {
  final String userId;
  final String userName;
  final String userRole;
  final int level;
  final bool approved;

  ApprovalChainStep({
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.level,
    required this.approved,
  });

  factory ApprovalChainStep.fromJson(Map<String, dynamic> json) {
    return ApprovalChainStep(
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      userRole: json['userRole'] ?? '',
      level: json['level'] ?? 0,
      approved: json['approved'] ?? false,
    );
  }
}

class OrderItem {
  final String? id;
  final String productId;
  final String productName;
  final String productCode;
  final String unit;
  final String baseUnit; // The base unit (Kg, Liter, MT, PCS, etc.)
  final double? packingSize; // Size per pack
  final double basePrice; // Reference base price
  final double rate;
  final double gstPercent;
  final double priceWithGst;
  final List<String> images;
  final String? consigneeId; // For multiple delivery orders
  final String? consigneeName; // For multiple delivery orders
  final String? consigneeAddress; // Consignee address
  final String? consigneeCity; // Consignee city
  final String? consigneeState; // Consignee state
  final List<Map<String, dynamic>>
      packingSizes; // Available packing sizes from product
  Map<String, dynamic>?
      selectedPackingSize; // Selected packing size {size, uom}
  String? assignedPlantName; // Plant assigned by Plant Manager
  String? assignedPlantCode;
  int? creditPeriodDays;
  double quantity; // Changed to double for decimal support
  double get amount => rate * quantity;
  double get amountWithGst =>
      priceWithGst > 0 ? priceWithGst * quantity : amount;

  OrderItem({
    this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unit,
    this.baseUnit = 'PCS',
    this.packingSize,
    this.basePrice = 0,
    required this.rate,
    this.gstPercent = 0,
    this.priceWithGst = 0,
    this.images = const [],
    this.quantity = 0,
    this.consigneeId,
    this.consigneeName,
    this.consigneeAddress,
    this.consigneeCity,
    this.consigneeState,
    this.packingSizes = const [],
    this.selectedPackingSize,
    this.assignedPlantName,
    this.assignedPlantCode,
    this.creditPeriodDays,
  });

  String? get primaryImage => images.isNotEmpty ? images.first : null;

  // Check if unit supports decimal input
  bool get supportsDecimal {
    final lowerUnit = baseUnit.toLowerCase();
    return lowerUnit == 'mt' ||
        lowerUnit == 'kg' ||
        lowerUnit == 'liter' ||
        lowerUnit == 'litre';
  }

  // Get unit label for display
  String get unitLabel {
    final lowerUnit = baseUnit.toLowerCase();
    if (lowerUnit == 'mt') return 'MT';
    if (lowerUnit == 'kg') return 'Kg';
    if (lowerUnit == 'liter' || lowerUnit == 'litre') return 'Ltr';
    return baseUnit;
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    final consignee = json['consignee'];
    // Build packing display like "50 Kg" from packingSize and unit
    String unitDisplay = product?['unit'] ?? 'PCS';
    String baseUnit = product?['unit'] ?? 'PCS';
    final packingSize =
        double.tryParse(product?['packingSize']?.toString() ?? '');
    if (packingSize != null && packingSize > 0) {
      final sizeStr = packingSize % 1 == 0
          ? packingSize.toInt().toString()
          : packingSize.toString();
      unitDisplay = '$sizeStr $unitDisplay';
    }

    return OrderItem(
      id: json['id'],
      productId: json['productId'] ?? '',
      productName: product?['name'] ?? '',
      productCode: product?['code'] ?? '',
      unit: unitDisplay,
      baseUnit: baseUnit,
      packingSize: packingSize,
      rate: double.tryParse(json['rate']?.toString() ?? '0') ?? 0,
      images: product?['images'] != null
          ? List<String>.from(product['images'])
          : [],
      quantity: double.tryParse(json['quantity']?.toString() ?? '0') ?? 0,
      consigneeId: json['consigneeId'],
      consigneeName: consignee?['name'],
      consigneeAddress: consignee?['address'],
      consigneeCity: consignee?['city'],
      consigneeState: consignee?['state'],
      packingSizes: product?['packingSizes'] != null
          ? List<Map<String, dynamic>>.from(product['packingSizes'])
          : [],
      selectedPackingSize: json['selectedPackingSize'] != null
          ? Map<String, dynamic>.from(json['selectedPackingSize'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
      if (selectedPackingSize != null)
        'selectedPackingSize': selectedPackingSize,
    };
  }
}

class SalesOrder {
  final String? id;
  final String? orderNo;
  final String distributorId;
  final String? distributorName;
  final String? distributorCode;
  final double? lastApprovedCreditLimit;
  final double? lastApprovedUreaConsumption;
  final String? consigneeId;
  final String? consigneeName;
  final String? shipToName;
  final String? shipToAddress;
  final String categoryId;
  final String? categoryName;
  final List<OrderItem> items;
  final double totalAmount;
  final String status;
  final String? createdBy;
  final String? creatorName;
  final DateTime? createdAt;
  final DateTime? dueDate;
  final String? plantName; // Plant name when assigned by Plant Manager
  final String? plantCode; // Plant code when assigned by Plant Manager
  final List<ApprovalChainStep>? approvalChain; // Dynamic approval chain
  final int? currentApprovalStep; // Current step in approval chain
  final bool isNextApprover; // Whether current user is the next approver
  final List<OrderConsigneeInfo>? orderConsignees; // Per-delivery ship to info

  SalesOrder({
    this.id,
    this.orderNo,
    required this.distributorId,
    this.distributorName,
    this.distributorCode,
    this.lastApprovedCreditLimit,
    this.lastApprovedUreaConsumption,
    this.consigneeId,
    this.consigneeName,
    this.shipToName,
    this.shipToAddress,
    required this.categoryId,
    this.categoryName,
    required this.items,
    required this.totalAmount,
    this.status = 'PENDING',
    this.createdBy,
    this.creatorName,
    this.createdAt,
    this.dueDate,
    this.plantName,
    this.plantCode,
    this.approvalChain,
    this.currentApprovalStep,
    this.isNextApprover = true,
    this.orderConsignees,
  });

  // Get effective credit limit from last approved
  double? get effectiveCreditLimit => lastApprovedCreditLimit;

  factory SalesOrder.fromJson(Map<String, dynamic> json) {
    final distributor = json['distributor'];
    final consignee = json['consignee'];
    final creator = json['creator'];
    final itemsList = json['items'] as List<dynamic>? ?? [];

    // Get plant info from plantAssignments array (if exists)
    String? plantName;
    String? plantCode;
    final plantAssignments = json['plantAssignments'] as List<dynamic>?;
    // Build per-item plant assignment map: itemId -> {plantName, plantCode, creditPeriodDays}
    final Map<String, Map<String, dynamic>> itemPlantMap = {};
    if (plantAssignments != null && plantAssignments.isNotEmpty) {
      final plant = plantAssignments.first['plant'];
      if (plant != null) {
        plantName = plant['name'];
        plantCode = plant['code'];
      }
      for (final pa in plantAssignments) {
        final itemId = pa['salesOrderItemId'];
        final paPlant = pa['plant'];
        if (itemId != null && paPlant != null) {
          itemPlantMap[itemId] = {
            'plantName': paPlant['name'],
            'plantCode': paPlant['code'],
            'creditPeriodDays': pa['creditPeriodDays'],
          };
        }
      }
    }

    // Parse approval chain
    List<ApprovalChainStep>? approvalChain;
    final approvalChainJson = json['approvalChain'] as List<dynamic>?;
    if (approvalChainJson != null) {
      approvalChain = approvalChainJson
          .map((step) =>
              ApprovalChainStep.fromJson(step as Map<String, dynamic>))
          .toList();
    }

    return SalesOrder(
      id: json['id'],
      orderNo: json['orderNo'],
      distributorId: json['distributorId'] ?? '',
      distributorName: distributor?['name'],
      distributorCode: distributor?['code'],
      lastApprovedCreditLimit: json['lastApprovedCreditLimit'] != null
          ? double.tryParse(json['lastApprovedCreditLimit'].toString())
          : null,
      lastApprovedUreaConsumption: json['lastApprovedUreaConsumption'] != null
          ? double.tryParse(json['lastApprovedUreaConsumption'].toString())
          : null,
      consigneeId: json['consigneeId'],
      consigneeName: consignee?['name'],
      shipToName: json['shipToName'],
      shipToAddress: json['shipToAddress'],
      categoryId: json['categoryId'] ?? '',
      categoryName: json['category']?['name'],
      items: itemsList.map((item) {
        final orderItem = OrderItem.fromJson(item);
        // Apply plant assignment if available
        final plantInfo = itemPlantMap[item['id']];
        if (plantInfo != null) {
          orderItem.assignedPlantName = plantInfo['plantName'];
          orderItem.assignedPlantCode = plantInfo['plantCode'];
          orderItem.creditPeriodDays = plantInfo['creditPeriodDays'];
        }
        return orderItem;
      }).toList(),
      totalAmount: double.tryParse(json['totalAmount']?.toString() ?? '0') ?? 0,
      status: json['status'] ?? 'PENDING',
      createdBy: json['createdBy'],
      creatorName: creator?['name'],
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
      plantName: plantName,
      plantCode: plantCode,
      approvalChain: approvalChain,
      currentApprovalStep: json['currentApprovalStep'],
      isNextApprover: json['isNextApprover'] ?? true,
      orderConsignees: (json['orderConsignees'] as List<dynamic>?)
          ?.map((oc) => OrderConsigneeInfo.fromJson(oc as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'distributorId': distributorId,
      if (consigneeId != null) 'consigneeId': consigneeId,
      if (shipToName != null) 'shipToName': shipToName,
      if (shipToAddress != null) 'shipToAddress': shipToAddress,
      'categoryId': categoryId,
      'items':
          items.where((i) => i.quantity > 0).map((i) => i.toJson()).toList(),
      if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
    };
  }

  String get statusDisplay {
    switch (status) {
      case 'PENDING':
        return 'Pending';
      case 'APPROVED_L1':
        return 'Approved L1';
      case 'APPROVED_L2':
        return 'Approved L2';
      case 'APPROVED_L3':
        return 'Approved L3';
      case 'SUBMITTED_TO_PLANT':
        return 'Submitted to Plant';
      case 'COMPLETED':
        return 'Completed';
      case 'REJECTED':
        return 'Rejected';
      default:
        return status;
    }
  }
}

class OrderConsigneeInfo {
  final String? id;
  final String? consigneeId;
  final bool isSelfDelivery;
  final String? selfDeliveryNote;
  final String? shipToName;
  final String? shipToAddress;

  OrderConsigneeInfo({
    this.id,
    this.consigneeId,
    this.isSelfDelivery = false,
    this.selfDeliveryNote,
    this.shipToName,
    this.shipToAddress,
  });

  factory OrderConsigneeInfo.fromJson(Map<String, dynamic> json) {
    return OrderConsigneeInfo(
      id: json['id'],
      consigneeId: json['consigneeId'],
      isSelfDelivery: json['isSelfDelivery'] ?? false,
      selfDeliveryNote: json['selfDeliveryNote'],
      shipToName: json['shipToName'],
      shipToAddress: json['shipToAddress'],
    );
  }
}
