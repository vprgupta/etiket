class AdminDashboardMetrics {
  final double totalGmv;
  final int totalBookings;
  final int activeTrips;
  final int pendingOperatorVerifications;
  final int pendingVehicleVerifications;
  final int openDisputes;
  final int pendingRefunds;

  const AdminDashboardMetrics({
    required this.totalGmv,
    required this.totalBookings,
    required this.activeTrips,
    required this.pendingOperatorVerifications,
    required this.pendingVehicleVerifications,
    required this.openDisputes,
    required this.pendingRefunds,
  });

  factory AdminDashboardMetrics.fromJson(Map<String, dynamic> json) =>
      AdminDashboardMetrics(
        totalGmv: (json['total_gmv'] as num?)?.toDouble() ?? 0.0,
        totalBookings: json['total_bookings'] as int? ?? 0,
        activeTrips: json['active_trips'] as int? ?? 0,
        pendingOperatorVerifications:
            json['pending_operator_verifications'] as int? ?? 0,
        pendingVehicleVerifications:
            json['pending_vehicle_verifications'] as int? ?? 0,
        openDisputes: json['open_disputes'] as int? ?? 0,
        pendingRefunds: json['pending_refunds'] as int? ?? 0,
      );
}

class RefundRecord {
  final String id;
  final String bookingId;
  final double amount;
  final String reason;
  final String status;
  final DateTime createdAt;

  const RefundRecord({
    required this.id,
    required this.bookingId,
    required this.amount,
    required this.reason,
    required this.status,
    required this.createdAt,
  });

  factory RefundRecord.fromJson(Map<String, dynamic> json) => RefundRecord(
        id: json['id'] as String,
        bookingId: json['booking_id'] as String,
        amount: (json['amount'] as num).toDouble(),
        reason: json['reason'] as String,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class AuditLogEntry {
  final String id;
  final String actorRole;
  final String action;
  final String resourceType;
  final String resourceId;
  final Map<String, dynamic> details;
  final DateTime createdAt;

  const AuditLogEntry({
    required this.id,
    required this.actorRole,
    required this.action,
    required this.resourceType,
    required this.resourceId,
    required this.details,
    required this.createdAt,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
        id: json['id'] as String,
        actorRole: json['actor_role'] as String,
        action: json['action'] as String,
        resourceType: json['resource_type'] as String,
        resourceId: json['resource_id'] as String,
        details: Map<String, dynamic>.from(
            json['details_json'] as Map? ?? const {}),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
