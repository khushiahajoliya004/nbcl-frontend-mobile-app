class WeeklyPlan {
  final String id;
  final String salesmanId;
  final String salesmanName;
  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final String status; // Draft, Submitted, Approved, Rejected
  final String? approvedBy;
  final String? approverName;
  final DateTime? approvedAt;
  final String? remarks;
  final List<DayPlan> dayPlans;
  final DateTime createdAt;

  WeeklyPlan({
    required this.id,
    required this.salesmanId,
    required this.salesmanName,
    required this.weekStartDate,
    required this.weekEndDate,
    required this.status,
    this.approvedBy,
    this.approverName,
    this.approvedAt,
    this.remarks,
    required this.dayPlans,
    required this.createdAt,
  });

  factory WeeklyPlan.fromJson(Map<String, dynamic> json) {
    return WeeklyPlan(
      id: json['id'] ?? '',
      salesmanId: json['salesmanId'] ?? '',
      salesmanName: json['salesmanName'] ?? 'Unknown',
      weekStartDate: json['weekStartDate'] != null
          ? DateTime.parse(json['weekStartDate'])
          : DateTime.now(),
      weekEndDate: json['weekEndDate'] != null
          ? DateTime.parse(json['weekEndDate'])
          : DateTime.now(),
      status: json['status'] ?? 'Draft',
      approvedBy: json['approvedBy'],
      approverName: json['approverName'],
      approvedAt:
          json['approvedAt'] != null ? DateTime.parse(json['approvedAt']) : null,
      remarks: json['remarks'],
      dayPlans: json['dayPlans'] != null
          ? (json['dayPlans'] as List).map((d) => DayPlan.fromJson(d)).toList()
          : [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  int get totalVisits => dayPlans.fold(0, (sum, day) => sum + day.distributors.length);
  
  bool get canEdit => status == 'Draft' || status == 'Rejected';
  bool get canSubmit => status == 'Draft' && totalVisits > 0;
}

class DayPlan {
  final String dayName; // Monday, Tuesday, etc.
  final DateTime date;
  final List<PlannedDistributor> distributors;

  DayPlan({
    required this.dayName,
    required this.date,
    required this.distributors,
  });

  factory DayPlan.fromJson(Map<String, dynamic> json) {
    return DayPlan(
      dayName: json['dayName'] ?? '',
      date: json['date'] != null ? DateTime.parse(json['date']) : DateTime.now(),
      distributors: json['distributors'] != null
          ? (json['distributors'] as List)
              .map((d) => PlannedDistributor.fromJson(d))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayName': dayName,
      'date': date.toIso8601String().split('T')[0],
      'distributors': distributors.map((d) => d.toJson()).toList(),
    };
  }
}

class PlannedDistributor {
  final String distributorId;
  final String distributorName;
  final String distributorCode;
  final String? visitTime;
  final String activityType;
  final String? comments;

  PlannedDistributor({
    required this.distributorId,
    required this.distributorName,
    required this.distributorCode,
    this.visitTime,
    required this.activityType,
    this.comments,
  });

  factory PlannedDistributor.fromJson(Map<String, dynamic> json) {
    return PlannedDistributor(
      distributorId: json['distributorId'] ?? '',
      distributorName: json['distributorName'] ?? 'Unknown',
      distributorCode: json['distributorCode'] ?? '',
      visitTime: json['visitTime'],
      activityType: json['activityType'] ?? 'Order',
      comments: json['comments'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'distributorId': distributorId,
      'distributorName': distributorName,
      'distributorCode': distributorCode,
      'visitTime': visitTime,
      'activityType': activityType,
      'comments': comments,
    };
  }
}
