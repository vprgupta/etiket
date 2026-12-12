import 'trip_models.dart';

class OperatorProfile {
  final String id;
  final String companyName;
  final String registrationNumber;
  final String contactEmail;
  final String contactPhone;
  final String? description;
  final String verificationStatus;
  final double ratingAvg;
  final int totalReviews;

  const OperatorProfile({
    required this.id,
    required this.companyName,
    required this.registrationNumber,
    required this.contactEmail,
    required this.contactPhone,
    this.description,
    required this.verificationStatus,
    required this.ratingAvg,
    required this.totalReviews,
  });

  factory OperatorProfile.fromJson(Map<String, dynamic> json) =>
      OperatorProfile(
        id: json['id'] as String,
        companyName: json['company_name'] as String,
        registrationNumber: json['registration_number'] as String,
        contactEmail: json['contact_email'] as String,
        contactPhone: json['contact_phone'] as String,
        description: json['description'] as String?,
        verificationStatus: json['verification_status'] as String,
        ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
        totalReviews: json['total_reviews'] as int? ?? 0,
      );
}

class OperatorDashboardMetrics {
  final int activeTripsToday;
  final int totalBookingsToday;
  final double occupancyPercent;
  final double revenueToday;
  final double revenueMonth;
  final int pendingCheckIns;
  final String verificationStatus;

  const OperatorDashboardMetrics({
    required this.activeTripsToday,
    required this.totalBookingsToday,
    required this.occupancyPercent,
    required this.revenueToday,
    required this.revenueMonth,
    required this.pendingCheckIns,
    required this.verificationStatus,
  });

  factory OperatorDashboardMetrics.fromJson(Map<String, dynamic> json) =>
      OperatorDashboardMetrics(
        activeTripsToday: json['active_trips_today'] as int? ?? 0,
        totalBookingsToday: json['total_bookings_today'] as int? ?? 0,
        occupancyPercent:
            (json['occupancy_percent'] as num?)?.toDouble() ?? 0.0,
        revenueToday: (json['revenue_today'] as num?)?.toDouble() ?? 0.0,
        revenueMonth: (json['revenue_month'] as num?)?.toDouble() ?? 0.0,
        pendingCheckIns: json['pending_check_ins'] as int? ?? 0,
        verificationStatus:
            json['verification_status'] as String? ?? 'pending',
      );
}

class VehicleRecord {
  final String id;
  final String registrationPlate;
  final String makeModel;
  final String coachClass;
  final int totalSeats;
  final String seatLayoutId;
  final String verificationStatus;
  final bool isActive;
  final List<VehiclePhoto> photos;

  const VehicleRecord({
    required this.id,
    required this.registrationPlate,
    required this.makeModel,
    required this.coachClass,
    required this.totalSeats,
    required this.seatLayoutId,
    required this.verificationStatus,
    required this.isActive,
    required this.photos,
  });

  factory VehicleRecord.fromJson(Map<String, dynamic> json) => VehicleRecord(
        id: json['id'] as String,
        registrationPlate: json['registration_plate'] as String,
        makeModel: json['make_model'] as String,
        coachClass: json['coach_class'] as String,
        totalSeats: json['total_seats'] as int,
        seatLayoutId: json['seat_layout_id'] as String,
        verificationStatus: json['verification_status'] as String,
        isActive: json['is_active'] as bool? ?? true,
        photos: (json['photos'] as List<dynamic>? ?? [])
            .map((e) => VehiclePhoto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SeatLayoutTemplate {
  final String id;
  final String name;
  final int totalDecks;
  final int rows;
  final int columns;
  final List<Map<String, dynamic>> layoutCells;

  const SeatLayoutTemplate({
    required this.id,
    required this.name,
    required this.totalDecks,
    required this.rows,
    required this.columns,
    required this.layoutCells,
  });

  factory SeatLayoutTemplate.fromJson(Map<String, dynamic> json) =>
      SeatLayoutTemplate(
        id: json['id'] as String,
        name: json['name'] as String,
        totalDecks: json['total_decks'] as int,
        rows: json['rows'] as int,
        columns: json['columns'] as int,
        layoutCells: (json['layout_json'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
}

class RouteRecord {
  final String id;
  final String name;
  final String originCity;
  final String destinationCity;
  final double distanceKm;
  final int estimatedDurationMin;
  final List<StopInfo> stops;

  const RouteRecord({
    required this.id,
    required this.name,
    required this.originCity,
    required this.destinationCity,
    required this.distanceKm,
    required this.estimatedDurationMin,
    required this.stops,
  });

  factory RouteRecord.fromJson(Map<String, dynamic> json) => RouteRecord(
        id: json['id'] as String,
        name: json['name'] as String,
        originCity: json['origin_city'] as String,
        destinationCity: json['destination_city'] as String,
        distanceKm: (json['distance_km'] as num).toDouble(),
        estimatedDurationMin: json['estimated_duration_min'] as int,
        stops: (json['stops'] as List<dynamic>? ?? [])
            .map((e) => StopInfo.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ManifestPassenger {
  final String bookingId;
  final String bookingReference;
  final String seatCode;
  final String passengerName;
  final String passengerStatus;
  final String boardingStop;
  final String dropoffStop;

  const ManifestPassenger({
    required this.bookingId,
    required this.bookingReference,
    required this.seatCode,
    required this.passengerName,
    required this.passengerStatus,
    required this.boardingStop,
    required this.dropoffStop,
  });

  factory ManifestPassenger.fromJson(Map<String, dynamic> json) =>
      ManifestPassenger(
        bookingId: json['booking_id'] as String,
        bookingReference: json['booking_reference'] as String,
        seatCode: json['seat_code'] as String,
        passengerName: json['passenger_name'] as String,
        passengerStatus: json['booking_status'] as String,
        boardingStop: json['boarding_stop'] as String,
        dropoffStop: json['dropoff_stop'] as String,
      );
}
