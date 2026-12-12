class Amenity {
  final String id;
  final String code;
  final String label;
  final String iconName;

  const Amenity({
    required this.id,
    required this.code,
    required this.label,
    required this.iconName,
  });

  factory Amenity.fromJson(Map<String, dynamic> json) => Amenity(
        id: json['id'] as String,
        code: json['code'] as String,
        label: json['label'] as String,
        iconName: json['icon_name'] as String? ?? 'check_circle',
      );
}

class VehiclePhoto {
  final String id;
  final String url;
  final String? caption;
  final String category;
  final int sortOrder;
  final bool isPrimary;

  const VehiclePhoto({
    required this.id,
    required this.url,
    this.caption,
    required this.category,
    required this.sortOrder,
    required this.isPrimary,
  });

  factory VehiclePhoto.fromJson(Map<String, dynamic> json) => VehiclePhoto(
        id: json['id'] as String,
        url: json['url'] as String,
        caption: json['caption'] as String?,
        category: json['category'] as String? ?? 'interior',
        sortOrder: json['sort_order'] as int? ?? 0,
        isPrimary: json['is_primary'] as bool? ?? false,
      );
}

class StopInfo {
  final String id;
  final String name;
  final String city;
  final String? address;
  final int sequenceOrder;
  final int offsetMinutes;
  final double latitude;
  final double longitude;

  const StopInfo({
    required this.id,
    required this.name,
    required this.city,
    this.address,
    required this.sequenceOrder,
    required this.offsetMinutes,
    required this.latitude,
    required this.longitude,
  });

  factory StopInfo.fromJson(Map<String, dynamic> json) => StopInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        city: json['city'] as String,
        address: json['address'] as String?,
        sequenceOrder: json['sequence_order'] as int,
        offsetMinutes: json['offset_minutes'] as int? ?? 0,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );
}

class TripSummary {
  final String id;
  final String operatorId;
  final String operatorName;
  final double? operatorRating;
  final int reviewsCount;
  final bool operatorVerified;
  final bool photosVerified;
  final bool hasSamplePhotos;
  final String vehicleId;
  final String vehicleModel;
  final String coachClass;
  final String? primaryPhotoUrl;
  final List<VehiclePhoto> photos;
  final List<Amenity> amenities;
  final String routeName;
  final String originCity;
  final String destinationCity;
  final String boardingPoint;
  final String dropoffPoint;
  final String cancellationPolicy;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final int durationMinutes;
  final double baseFare;
  final String currency;
  final int availableSeatsCount;
  final int totalSeatsCount;
  final String status;

  const TripSummary({
    required this.id,
    required this.operatorId,
    required this.operatorName,
    this.operatorRating,
    this.reviewsCount = 0,
    required this.operatorVerified,
    this.photosVerified = false,
    this.hasSamplePhotos = false,
    required this.vehicleId,
    required this.vehicleModel,
    required this.coachClass,
    this.primaryPhotoUrl,
    required this.photos,
    required this.amenities,
    required this.routeName,
    required this.originCity,
    required this.destinationCity,
    this.boardingPoint = '',
    this.dropoffPoint = '',
    this.cancellationPolicy = '90% refund up to 4 hrs before departure',
    required this.departureTime,
    required this.arrivalTime,
    required this.durationMinutes,
    required this.baseFare,
    required this.currency,
    required this.availableSeatsCount,
    required this.totalSeatsCount,
    required this.status,
  });

  factory TripSummary.fromJson(Map<String, dynamic> json) => TripSummary(
        id: json['id'] as String,
        operatorId: json['operator_id'] as String,
        operatorName: json['operator_name'] as String,
        operatorRating: (json['operator_rating'] as num?)?.toDouble(),
        reviewsCount: json['reviews_count'] as int? ?? 0,
        operatorVerified: json['operator_verified'] as bool? ?? false,
        photosVerified: json['photos_verified'] as bool? ?? false,
        hasSamplePhotos: json['has_sample_photos'] as bool? ?? false,
        vehicleId: json['vehicle_id'] as String,
        vehicleModel: json['vehicle_model'] as String,
        coachClass: json['coach_class'] as String,
        primaryPhotoUrl: json['primary_photo_url'] as String?,
        photos: (json['photos'] as List<dynamic>? ?? [])
            .map((e) => VehiclePhoto.fromJson(e as Map<String, dynamic>))
            .toList(),
        amenities: (json['amenities'] as List<dynamic>? ?? [])
            .map((e) => Amenity.fromJson(e as Map<String, dynamic>))
            .toList(),
        routeName: json['route_name'] as String,
        originCity: json['origin_city'] as String,
        destinationCity: json['destination_city'] as String,
        boardingPoint: json['boarding_point'] as String? ?? '',
        dropoffPoint: json['dropoff_point'] as String? ?? '',
        cancellationPolicy: json['cancellation_policy'] as String? ??
            '90% refund up to 4 hrs before departure',
        departureTime: DateTime.parse(json['departure_time'] as String),
        arrivalTime: DateTime.parse(json['arrival_time'] as String),
        durationMinutes: json['duration_minutes'] as int? ?? 0,
        baseFare: (json['base_fare'] as num).toDouble(),
        currency: json['currency'] as String? ?? 'NPR',
        availableSeatsCount: json['available_seats_count'] as int? ?? 0,
        totalSeatsCount: json['total_seats_count'] as int? ?? 0,
        status: json['status'] as String? ?? 'scheduled',
      );
}

class TripDetail extends TripSummary {
  final List<StopInfo> stops;

  const TripDetail({
    required super.id,
    required super.operatorId,
    required super.operatorName,
    super.operatorRating,
    super.reviewsCount = 0,
    required super.operatorVerified,
    super.photosVerified = false,
    super.hasSamplePhotos = false,
    required super.vehicleId,
    required super.vehicleModel,
    required super.coachClass,
    super.primaryPhotoUrl,
    required super.photos,
    required super.amenities,
    required super.routeName,
    required super.originCity,
    required super.destinationCity,
    super.boardingPoint = '',
    super.dropoffPoint = '',
    super.cancellationPolicy = '90% refund up to 4 hrs before departure',
    required super.departureTime,
    required super.arrivalTime,
    required super.durationMinutes,
    required super.baseFare,
    required super.currency,
    required super.availableSeatsCount,
    required super.totalSeatsCount,
    required super.status,
    required this.stops,
  });

  factory TripDetail.fromJson(Map<String, dynamic> json) {
    final s = TripSummary.fromJson(json);
    return TripDetail(
      id: s.id,
      operatorId: s.operatorId,
      operatorName: s.operatorName,
      operatorRating: s.operatorRating,
      reviewsCount: s.reviewsCount,
      operatorVerified: s.operatorVerified,
      photosVerified: s.photosVerified,
      hasSamplePhotos: s.hasSamplePhotos,
      vehicleId: s.vehicleId,
      vehicleModel: s.vehicleModel,
      coachClass: s.coachClass,
      primaryPhotoUrl: s.primaryPhotoUrl,
      photos: s.photos,
      amenities: s.amenities,
      routeName: s.routeName,
      originCity: s.originCity,
      destinationCity: s.destinationCity,
      boardingPoint: s.boardingPoint,
      dropoffPoint: s.dropoffPoint,
      cancellationPolicy: s.cancellationPolicy,
      departureTime: s.departureTime,
      arrivalTime: s.arrivalTime,
      durationMinutes: s.durationMinutes,
      baseFare: s.baseFare,
      currency: s.currency,
      availableSeatsCount: s.availableSeatsCount,
      totalSeatsCount: s.totalSeatsCount,
      status: s.status,
      stops: (json['stops'] as List<dynamic>? ?? [])
          .map((e) => StopInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

enum SeatStatus {
  available,
  held,
  booked,
  blocked;

  static SeatStatus fromString(String value) {
    return SeatStatus.values.firstWhere(
      (s) => s.name == value.toLowerCase(),
      orElse: () => SeatStatus.blocked,
    );
  }
}

class TripSeat {
  final String id;
  final String seatCode;
  final int deck;
  final int rowIdx;
  final int colIdx;
  final String seatType;
  final double fare;
  final SeatStatus status;
  final DateTime? holdExpiresAt;
  final bool isHeldByCurrentUser;

  const TripSeat({
    required this.id,
    required this.seatCode,
    required this.deck,
    required this.rowIdx,
    required this.colIdx,
    required this.seatType,
    required this.fare,
    required this.status,
    this.holdExpiresAt,
    this.isHeldByCurrentUser = false,
  });

  factory TripSeat.fromJson(Map<String, dynamic> json) => TripSeat(
        id: json['id'] as String,
        seatCode: json['seat_code'] as String,
        deck: json['deck'] as int? ?? 1,
        rowIdx: json['row_idx'] as int,
        colIdx: json['col_idx'] as int,
        seatType: json['seat_type'] as String? ?? 'standard',
        fare: (json['fare'] as num).toDouble(),
        status: SeatStatus.fromString(json['status'] as String),
        holdExpiresAt: json['hold_expires_at'] != null
            ? DateTime.parse(json['hold_expires_at'] as String)
            : null,
        isHeldByCurrentUser: json['is_held_by_current_user'] as bool? ?? false,
      );

  TripSeat copyWith({
    SeatStatus? status,
    DateTime? holdExpiresAt,
    bool? isHeldByCurrentUser,
  }) =>
      TripSeat(
        id: id,
        seatCode: seatCode,
        deck: deck,
        rowIdx: rowIdx,
        colIdx: colIdx,
        seatType: seatType,
        fare: fare,
        status: status ?? this.status,
        holdExpiresAt: holdExpiresAt ?? this.holdExpiresAt,
        isHeldByCurrentUser: isHeldByCurrentUser ?? this.isHeldByCurrentUser,
      );
}

class TripSeatMapResponse {
  final String tripId;
  final int totalDecks;
  final int rows;
  final int columns;
  final String currency;
  final List<TripSeat> seats;

  const TripSeatMapResponse({
    required this.tripId,
    required this.totalDecks,
    required this.rows,
    required this.columns,
    required this.currency,
    required this.seats,
  });

  factory TripSeatMapResponse.fromJson(Map<String, dynamic> json) =>
      TripSeatMapResponse(
        tripId: json['trip_id'] as String,
        totalDecks: json['total_decks'] as int? ?? 1,
        rows: json['rows'] as int,
        columns: json['columns'] as int,
        currency: json['currency'] as String? ?? 'NPR',
        seats: (json['seats'] as List<dynamic>)
            .map((e) => TripSeat.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class GpsTelemetry {
  final String tripId;
  final double latitude;
  final double longitude;
  final double speedKmh;
  final double heading;
  final DateTime recordedAt;

  const GpsTelemetry({
    required this.tripId,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.heading,
    required this.recordedAt,
  });

  factory GpsTelemetry.fromJson(Map<String, dynamic> json) => GpsTelemetry(
        tripId: json['trip_id'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        speedKmh: (json['speed_kmh'] as num?)?.toDouble() ?? 0,
        heading: (json['heading'] as num?)?.toDouble() ?? 0,
        recordedAt: DateTime.parse(json['recorded_at'] as String),
      );
}

class ReviewItem {
  final String id;
  final String authorName;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  const ReviewItem({
    required this.id,
    required this.authorName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  factory ReviewItem.fromJson(Map<String, dynamic> json) => ReviewItem(
        id: json['id'] as String,
        authorName: json['author_name'] as String? ?? 'Passenger',
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
