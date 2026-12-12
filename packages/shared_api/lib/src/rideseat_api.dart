import 'package:shared_models/shared_models.dart';
import 'api_client.dart';

class RideSeatApi {
  final ApiClient client;

  const RideSeatApi(this.client);

  // ---------------- Auth & Users ----------------
  Future<AuthSession> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    UserRole role = UserRole.passenger,
    String? companyName,
    String? registrationNumber,
  }) async {
    final json = await client.post(
      '/auth/register',
      auth: false,
      body: {
        'email': email,
        'password': password,
        'full_name': fullName,
        'phone': phone,
        'role': role.name,
        if (companyName != null) 'company_name': companyName,
        if (registrationNumber != null)
          'registration_number': registrationNumber,
      },
    ) as Map<String, dynamic>;
    final session = AuthSession.fromJson(json);
    client.sessionController.setSession(session);
    return session;
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final json = await client.post(
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password},
    ) as Map<String, dynamic>;
    final session = AuthSession.fromJson(json);
    client.sessionController.setSession(session);
    return session;
  }

  Future<void> logout() async {
    final rt = client.sessionController.refreshToken;
    try {
      if (rt != null) {
        await client.post('/auth/logout', body: {'refresh_token': rt});
      }
    } finally {
      client.sessionController.clear();
    }
  }

  Future<UserProfile> getMe() async {
    final json = await client.get('/users/me') as Map<String, dynamic>;
    final profile = UserProfile.fromJson(json);
    client.sessionController.updateUser(profile);
    return profile;
  }

  Future<UserProfile> updateMe({String? fullName, String? phone}) async {
    final json = await client.patch('/users/me', body: {
      if (fullName != null) 'full_name': fullName,
      if (phone != null) 'phone': phone,
    }) as Map<String, dynamic>;
    final profile = UserProfile.fromJson(json);
    client.sessionController.updateUser(profile);
    return profile;
  }

  // ---------------- Discovery & Trips ----------------
  Future<List<String>> getSupportedCities() async {
    final data = await client.get('/routes/cities', auth: false) as List<dynamic>;
    return data.cast<String>();
  }

  Future<List<TripSummary>> searchTrips({
    String? origin,
    String? destination,
    String? date,
    String? coachClass,
  }) async {
    final query = <String, String>{};
    if (origin != null && origin.trim().isNotEmpty) {
      query['origin'] = origin.trim();
    }
    if (destination != null && destination.trim().isNotEmpty) {
      query['destination'] = destination.trim();
    }
    if (date != null && date.trim().isNotEmpty) {
      query['date'] = date.trim();
    }
    if (coachClass != null && coachClass.trim().isNotEmpty) {
      query['coach_class'] = coachClass.trim();
    }
    final data = await client.get('/trips/search', query: query, auth: false)
        as List<dynamic>;
    return data
        .map((e) => TripSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TripDetail> getTripDetail(String tripId) async {
    final json =
        await client.get('/trips/$tripId', auth: false) as Map<String, dynamic>;
    return TripDetail.fromJson(json);
  }

  Future<TripSeatMapResponse> getTripSeats(String tripId) async {
    final json = await client.get('/trips/$tripId/seats', auth: false)
        as Map<String, dynamic>;
    return TripSeatMapResponse.fromJson(json);
  }

  Future<List<ReviewItem>> getTripReviews(String tripId) async {
    final data =
        await client.get('/trips/$tripId/reviews', auth: false) as List<dynamic>;
    return data
        .map((e) => ReviewItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------- Holds, Bookings & Payments ----------------
  Future<SeatHold> acquireSeatHold({
    required String tripId,
    required List<String> seatCodes,
  }) async {
    final json = await client.post('/holds', body: {
      'trip_id': tripId,
      'seat_codes': seatCodes,
    }) as Map<String, dynamic>;
    return SeatHold.fromJson(json);
  }

  Future<void> releaseSeatHold(String holdId) async {
    await client.delete('/holds/$holdId');
  }

  Future<BookingRecord> createBooking({
    required String holdId,
    required String boardingStopId,
    required String dropoffStopId,
    required List<PassengerInput> passengers,
    bool whatsappOptIn = true,
    String? whatsappPhone,
    bool alarmEnabled = true,
    double alarmRadiusKm = 2.0,
    String? alarmAreaName,
    double? alarmLatitude,
    double? alarmLongitude,
  }) async {
    final json = await client.post('/bookings', body: {
      'hold_id': holdId,
      'boarding_stop_id': boardingStopId,
      'dropoff_stop_id': dropoffStopId,
      'passengers': passengers.map((e) => e.toJson()).toList(),
      'whatsapp_opt_in': whatsappOptIn,
      if (whatsappPhone != null && whatsappPhone.isNotEmpty)
        'whatsapp_phone': whatsappPhone,
      'alarm_enabled': alarmEnabled,
      'alarm_radius_km': alarmRadiusKm,
      if (alarmAreaName != null) 'alarm_area_name': alarmAreaName,
      if (alarmLatitude != null) 'alarm_latitude': alarmLatitude,
      if (alarmLongitude != null) 'alarm_longitude': alarmLongitude,
    }) as Map<String, dynamic>;
    return BookingRecord.fromJson(json);
  }

  Future<BookingRecord> updateBookingAlerts({
    required String bookingId,
    bool? whatsappOptIn,
    String? whatsappPhone,
    bool? alarmEnabled,
    double? alarmRadiusKm,
    String? alarmAreaName,
    double? alarmLatitude,
    double? alarmLongitude,
  }) async {
    final json = await client.patch('/bookings/$bookingId/alerts', body: {
      if (whatsappOptIn != null) 'whatsapp_opt_in': whatsappOptIn,
      if (whatsappPhone != null) 'whatsapp_phone': whatsappPhone,
      if (alarmEnabled != null) 'alarm_enabled': alarmEnabled,
      if (alarmRadiusKm != null) 'alarm_radius_km': alarmRadiusKm,
      if (alarmAreaName != null) 'alarm_area_name': alarmAreaName,
      if (alarmLatitude != null) 'alarm_latitude': alarmLatitude,
      if (alarmLongitude != null) 'alarm_longitude': alarmLongitude,
    }) as Map<String, dynamic>;
    return BookingRecord.fromJson(json);
  }

  Future<List<BookingRecord>> listMyBookings() async {
    final data = await client.get('/bookings') as List<dynamic>;
    return data
        .map((e) => BookingRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<BookingRecord> getBooking(String bookingId) async {
    final json =
        await client.get('/bookings/$bookingId') as Map<String, dynamic>;
    return BookingRecord.fromJson(json);
  }

  Future<BookingRecord> cancelBooking(String bookingId,
      {String reason = 'Passenger cancelled'}) async {
    final json = await client.post('/bookings/$bookingId/cancel',
        body: {'reason': reason}) as Map<String, dynamic>;
    return BookingRecord.fromJson(json);
  }

  Future<PaymentIntentRecord> createPaymentIntent({
    required String bookingId,
    String provider = 'card_gateway',
  }) async {
    final json = await client.post('/payments/intents', body: {
      'booking_id': bookingId,
      'provider': provider,
    }) as Map<String, dynamic>;
    return PaymentIntentRecord.fromJson(json);
  }

  Future<BookingRecord> confirmPayment({
    required String paymentId,
    required String verificationToken,
    required String signature,
  }) async {
    final json = await client.post('/payments/$paymentId/confirm', body: {
      'verification_token': verificationToken,
      'signature': signature,
    }) as Map<String, dynamic>;
    return BookingRecord.fromJson(json);
  }

  // ---------------- Tracking, Reviews & Support ----------------
  Future<GpsTelemetry> getTripTracking(String tripId) async {
    final json =
        await client.get('/tracking/trips/$tripId') as Map<String, dynamic>;
    return GpsTelemetry.fromJson(json);
  }

  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    await client.post('/reviews', body: {
      'booking_id': bookingId,
      'rating': rating,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
    });
  }

  Future<SupportTicket> createSupportTicket({
    required String category,
    required String subject,
    required String description,
    String? bookingId,
  }) async {
    final json = await client.post('/support/tickets', body: {
      'category': category,
      'subject': subject,
      'description': description,
      if (bookingId != null) 'booking_id': bookingId,
    }) as Map<String, dynamic>;
    return SupportTicket.fromJson(json);
  }

  Future<List<SupportTicket>> listSupportTickets() async {
    final data = await client.get('/support/tickets') as List<dynamic>;
    return data
        .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------- Operator Endpoints ----------------
  Future<OperatorDashboardMetrics> getOperatorDashboard() async {
    final json =
        await client.get('/operator/dashboard') as Map<String, dynamic>;
    return OperatorDashboardMetrics.fromJson(json);
  }

  Future<OperatorProfile> getOperatorProfile() async {
    final json = await client.get('/operator/profile') as Map<String, dynamic>;
    return OperatorProfile.fromJson(json);
  }

  Future<OperatorProfile> updateOperatorProfile({
    String? companyName,
    String? contactPhone,
    String? description,
  }) async {
    final json = await client.patch('/operator/profile', body: {
      if (companyName != null) 'company_name': companyName,
      if (contactPhone != null) 'contact_phone': contactPhone,
      if (description != null) 'description': description,
    }) as Map<String, dynamic>;
    return OperatorProfile.fromJson(json);
  }

  Future<List<VehicleRecord>> listOperatorVehicles() async {
    final data = await client.get('/operator/vehicles') as List<dynamic>;
    return data
        .map((e) => VehicleRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<VehicleRecord> createOperatorVehicle({
    required String registrationPlate,
    required String makeModel,
    required String coachClass,
    required String seatLayoutId,
  }) async {
    final json = await client.post('/operator/vehicles', body: {
      'registration_plate': registrationPlate,
      'make_model': makeModel,
      'coach_class': coachClass,
      'seat_layout_id': seatLayoutId,
    }) as Map<String, dynamic>;
    return VehicleRecord.fromJson(json);
  }

  Future<VehiclePhoto> addVehiclePhoto({
    required String vehicleId,
    required String url,
    required String category,
    String? caption,
    bool isPrimary = false,
  }) async {
    final json =
        await client.post('/operator/vehicles/$vehicleId/photos', body: {
      'url': url,
      'category': category,
      if (caption != null) 'caption': caption,
      'is_primary': isPrimary,
    }) as Map<String, dynamic>;
    return VehiclePhoto.fromJson(json);
  }

  Future<List<SeatLayoutTemplate>> listSeatLayouts() async {
    final data = await client.get('/operator/seat-layouts') as List<dynamic>;
    return data
        .map((e) => SeatLayoutTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SeatLayoutTemplate> createSeatLayout({
    required String name,
    required int totalDecks,
    required int rows,
    required int columns,
    required List<Map<String, dynamic>> layoutCells,
  }) async {
    final json = await client.post('/operator/seat-layouts', body: {
      'name': name,
      'total_decks': totalDecks,
      'rows': rows,
      'columns': columns,
      'layout_json': layoutCells,
    }) as Map<String, dynamic>;
    return SeatLayoutTemplate.fromJson(json);
  }

  Future<List<RouteRecord>> listOperatorRoutes() async {
    final data = await client.get('/operator/routes') as List<dynamic>;
    return data
        .map((e) => RouteRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RouteRecord> createOperatorRoute({
    required String name,
    required String originCity,
    required String destinationCity,
    required double distanceKm,
    required int estimatedDurationMin,
    required List<Map<String, dynamic>> stops,
  }) async {
    final json = await client.post('/operator/routes', body: {
      'name': name,
      'origin_city': originCity,
      'destination_city': destinationCity,
      'distance_km': distanceKm,
      'estimated_duration_min': estimatedDurationMin,
      'stops': stops,
    }) as Map<String, dynamic>;
    return RouteRecord.fromJson(json);
  }

  Future<List<TripSummary>> listOperatorTrips() async {
    final data = await client.get('/operator/trips') as List<dynamic>;
    return data
        .map((e) => TripSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TripSummary> createOperatorTrip({
    required String routeId,
    required String vehicleId,
    required DateTime departureTime,
    required DateTime arrivalTime,
    required double baseFare,
    String currency = 'NPR',
  }) async {
    final json = await client.post('/operator/trips', body: {
      'route_id': routeId,
      'vehicle_id': vehicleId,
      'departure_time': departureTime.toUtc().toIso8601String(),
      'arrival_time': arrivalTime.toUtc().toIso8601String(),
      'base_fare': baseFare,
      'currency': currency,
    }) as Map<String, dynamic>;
    return TripSummary.fromJson(json);
  }

  Future<List<ManifestPassenger>> getTripManifest(String tripId) async {
    final data =
        await client.get('/operator/trips/$tripId/manifest') as List<dynamic>;
    return data
        .map((e) => ManifestPassenger.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> checkInBooking(String bookingId) async {
    await client.post('/operator/bookings/$bookingId/check-in');
  }

  Future<UserProfile> createDriver({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final json = await client.post('/operator/drivers', body: {
      'email': email,
      'password': password,
      'full_name': fullName,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    }) as Map<String, dynamic>;
    return UserProfile.fromJson(json);
  }

  Future<void> pushTripGps({
    required String tripId,
    required double latitude,
    required double longitude,
    double speedKmh = 60,
    double heading = 0,
  }) async {
    await client.post('/tracking/trips/$tripId', body: {
      'latitude': latitude,
      'longitude': longitude,
      'speed_kmh': speedKmh,
      'heading': heading,
    });
  }

  // ---------------- Admin Endpoints ----------------
  Future<AdminDashboardMetrics> getAdminDashboard() async {
    final json = await client.get('/admin/dashboard') as Map<String, dynamic>;
    return AdminDashboardMetrics.fromJson(json);
  }

  Future<List<OperatorProfile>> listAdminOperators({String? status}) async {
    final data = await client.get(
      '/admin/operators',
      query: status != null ? {'status': status} : null,
    ) as List<dynamic>;
    return data
        .map((e) => OperatorProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OperatorProfile> verifyOperator({
    required String operatorId,
    required String status,
    String? notes,
  }) async {
    final json =
        await client.post('/admin/operators/$operatorId/verify', body: {
      'status': status,
      if (notes != null) 'notes': notes,
    }) as Map<String, dynamic>;
    return OperatorProfile.fromJson(json);
  }

  Future<List<VehicleRecord>> listAdminVehicles({String? status}) async {
    final data = await client.get(
      '/admin/vehicles',
      query: status != null ? {'status': status} : null,
    ) as List<dynamic>;
    return data
        .map((e) => VehicleRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<VehicleRecord> verifyVehicle({
    required String vehicleId,
    required String status,
  }) async {
    final json = await client.post('/admin/vehicles/$vehicleId/verify', body: {
      'status': status,
    }) as Map<String, dynamic>;
    return VehicleRecord.fromJson(json);
  }

  Future<List<UserProfile>> listAdminUsers() async {
    final data = await client.get('/admin/users') as List<dynamic>;
    return data
        .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserProfile> updateAdminUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    final json = await client.patch('/admin/users/$userId', body: {
      'is_active': isActive,
    }) as Map<String, dynamic>;
    return UserProfile.fromJson(json);
  }

  Future<List<BookingRecord>> listAdminBookings() async {
    final data = await client.get('/admin/bookings') as List<dynamic>;
    return data
        .map((e) => BookingRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<RefundRecord>> listRefunds() async {
    final data = await client.get('/refunds') as List<dynamic>;
    return data
        .map((e) => RefundRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RefundRecord> processRefund({
    required String refundId,
    required String status,
  }) async {
    final json = await client.post('/admin/refunds/$refundId/process', body: {
      'status': status,
    }) as Map<String, dynamic>;
    return RefundRecord.fromJson(json);
  }

  Future<List<SupportTicket>> listAdminDisputes() async {
    final data = await client.get('/admin/disputes') as List<dynamic>;
    return data
        .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupportTicket> resolveDispute({
    required String ticketId,
    required String status,
    required String resolutionNotes,
  }) async {
    final json = await client.patch('/admin/disputes/$ticketId', body: {
      'status': status,
      'resolution_notes': resolutionNotes,
    }) as Map<String, dynamic>;
    return SupportTicket.fromJson(json);
  }

  Future<List<AuditLogEntry>> listAuditLogs() async {
    final data = await client.get('/admin/audit-logs') as List<dynamic>;
    return data
        .map((e) => AuditLogEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
