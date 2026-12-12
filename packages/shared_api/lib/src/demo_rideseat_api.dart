import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_models/shared_models.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'rideseat_api.dart';
import 'session_controller.dart';

class DemoModeController extends ChangeNotifier {
  bool _enabled;
  DemoModeController({bool initialEnabled = false}) : _enabled = initialEnabled;

  bool get enabled => _enabled;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
  }

  void toggle() => setEnabled(!_enabled);
}

/// Stateful in-memory simulator implementing the full RideSeat backend contract
/// for offline/preview walkthroughs. Clearly separated from live API data.
class DemoRideSeatApi implements RideSeatApi {
  @override
  final ApiClient client;
  final SessionController sessionController;

  final StreamController<Map<String, dynamic>> _seatStreamCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _trackingStreamCtrl =
      StreamController<Map<String, dynamic>>.broadcast();

  late List<TripDetail> _trips;
  late Map<String, TripSeatMapResponse> _seatMaps;
  final Map<String, SeatHold> _holds = {};
  final List<BookingRecord> _bookings = [];
  final Map<String, PaymentIntentRecord> _payments = {};
  final Map<String, GpsTelemetry> _latestTelemetry = {};
  final List<SupportTicket> _tickets = [];
  final List<RefundRecord> _refunds = [];
  final List<AuditLogEntry> _auditLogs = [];
  final List<VehicleRecord> _vehicles = [];
  final List<SeatLayoutTemplate> _layouts = [];
  final List<RouteRecord> _routes = [];
  late OperatorProfile _operatorProfile;

  DemoRideSeatApi({
    required this.client,
    required this.sessionController,
  }) {
    _seed();
  }

  Stream<Map<String, dynamic>> seatUpdatesFor(String tripId) =>
      _seatStreamCtrl.stream.where((e) => e['trip_id'] == tripId);

  Stream<Map<String, dynamic>> trackingUpdatesFor(String tripId) =>
      _trackingStreamCtrl.stream.where((e) => e['trip_id'] == tripId);

  void _seed() {
    final now = DateTime.now().toUtc();
    _operatorProfile = const OperatorProfile(
      id: 'demo-op-1',
      companyName: 'Alpine Executive Coaches (Demo)',
      registrationNumber: 'DEMO-OP-2026',
      contactEmail: 'dispatch@alpine.demo',
      contactPhone: '+9779800000100',
      description: 'Simulated executive and sleeper fleet for offline preview.',
      verificationStatus: 'verified',
      ratingAvg: 4.9,
      totalReviews: 142,
    );

    const stopsKtmPkr = [
      StopInfo(
        id: 'stop-ktm-1',
        name: 'Kalanki Tourist Bay',
        city: 'Kathmandu',
        address: 'Ring Road, Kalanki',
        sequenceOrder: 1,
        offsetMinutes: 0,
        latitude: 27.6934,
        longitude: 85.2815,
      ),
      StopInfo(
        id: 'stop-ktm-2',
        name: 'Kurintar Riverside Hub',
        city: 'Kurintar',
        address: 'Prithvi Highway',
        sequenceOrder: 2,
        offsetMinutes: 170,
        latitude: 27.8617,
        longitude: 84.6322,
      ),
      StopInfo(
        id: 'stop-ktm-3',
        name: 'Lakeside Tourist Park',
        city: 'Pokhara',
        address: 'Lakeside Rd, Ward 6',
        sequenceOrder: 3,
        offsetMinutes: 360,
        latitude: 28.2096,
        longitude: 83.9595,
      ),
    ];

    const stopsKtmCht = [
      StopInfo(
        id: 'stop-cht-1',
        name: 'Sorhakhutte Lounge',
        city: 'Kathmandu',
        address: 'Thamel North Gate',
        sequenceOrder: 1,
        offsetMinutes: 0,
        latitude: 27.7196,
        longitude: 85.3087,
      ),
      StopInfo(
        id: 'stop-cht-2',
        name: 'Mugling Bridge Stop',
        city: 'Mugling',
        address: 'Narayangadh Junction',
        sequenceOrder: 2,
        offsetMinutes: 150,
        latitude: 27.8543,
        longitude: 84.5608,
      ),
      StopInfo(
        id: 'stop-cht-3',
        name: 'Sauraha Safari Gate',
        city: 'Chitwan',
        address: 'Sauraha Chowk',
        sequenceOrder: 3,
        offsetMinutes: 270,
        latitude: 27.5798,
        longitude: 84.4945,
      ),
    ];

    const photosVolvo = [
      VehiclePhoto(
        id: 'ph-1',
        url: 'https://images.unsplash.com/photo-1544620347-c4fd4a3d5957?w=1200',
        caption: 'Sample Exterior Reference (Demo Preview)',
        category: 'exterior',
        sortOrder: 1,
        isPrimary: true,
      ),
      VehiclePhoto(
        id: 'ph-2',
        url: 'https://images.unsplash.com/photo-1570125909232-eb263c188f7e?w=1200',
        caption: 'Sample Recliner Cabin Reference (Demo Preview)',
        category: 'interior',
        sortOrder: 2,
        isPrimary: false,
      ),
      VehiclePhoto(
        id: 'ph-3',
        url: 'https://images.unsplash.com/photo-1509749837427-ac94a2553d0e?w=1200',
        caption: 'Sample Legroom Reference (Demo Preview)',
        category: 'legroom',
        sortOrder: 3,
        isPrimary: false,
      ),
    ];

    const amenities = [
      Amenity(id: 'am-1', code: 'wifi', label: 'Wi-Fi', iconName: 'wifi'),
      Amenity(id: 'am-2', code: 'ac', label: 'A/C', iconName: 'ac_unit'),
      Amenity(id: 'am-3', code: 'usb', label: 'USB-C', iconName: 'power'),
      Amenity(id: 'am-4', code: 'recliner', label: 'Sofa Seat', iconName: 'airline_seat_recline_extra'),
    ];

    _trips = [
      TripDetail(
        id: 'demo-trip-1',
        operatorId: 'demo-op-1',
        operatorName: 'Alpine Executive Coaches',
        operatorRating: null,
        reviewsCount: 0,
        operatorVerified: true,
        photosVerified: false,
        hasSamplePhotos: true,
        vehicleId: 'demo-veh-1',
        vehicleModel: 'Volvo 9800 Executive',
        coachClass: 'executive',
        primaryPhotoUrl: photosVolvo.first.url,
        photos: photosVolvo,
        amenities: amenities,
        routeName: 'Kathmandu → Pokhara Scenic Express',
        originCity: 'Kathmandu',
        destinationCity: 'Pokhara',
        boardingPoint: 'Kalanki Tourist Bay, Kathmandu',
        dropoffPoint: 'Lakeside Tourist Park, Pokhara',
        cancellationPolicy: '90% refund up to 4 hrs before departure',
        departureTime: now.add(const Duration(days: 1, hours: 2)),
        arrivalTime: now.add(const Duration(days: 1, hours: 8)),
        durationMinutes: 360,
        baseFare: 1600.0,
        currency: 'NPR',
        availableSeatsCount: 24,
        totalSeatsCount: 28,
        status: 'scheduled',
        stops: stopsKtmPkr,
      ),
      TripDetail(
        id: 'demo-trip-2',
        operatorId: 'demo-op-1',
        operatorName: 'Summit Sleeper Lines',
        operatorRating: null,
        reviewsCount: 0,
        operatorVerified: true,
        photosVerified: false,
        hasSamplePhotos: true,
        vehicleId: 'demo-veh-2',
        vehicleModel: 'Scania Touring Double-Deck',
        coachClass: 'sleeper',
        primaryPhotoUrl: photosVolvo[1].url,
        photos: [photosVolvo[1], photosVolvo[0], photosVolvo[2]],
        amenities: amenities,
        routeName: 'Kathmandu → Chitwan Express',
        originCity: 'Kathmandu',
        destinationCity: 'Chitwan',
        boardingPoint: 'Sorhakhutte Lounge, Kathmandu',
        dropoffPoint: 'Sauraha Safari Gate, Chitwan',
        cancellationPolicy: '90% refund up to 4 hrs before departure',
        departureTime: now.add(const Duration(days: 1, hours: 5)),
        arrivalTime: now.add(const Duration(days: 1, hours: 9, minutes: 30)),
        durationMinutes: 270,
        baseFare: 1250.0,
        currency: 'NPR',
        availableSeatsCount: 18,
        totalSeatsCount: 24,
        status: 'scheduled',
        stops: stopsKtmCht,
      ),
    ];

    _seatMaps = {
      'demo-trip-1': _buildSeatMap('demo-trip-1', decks: 1, rows: 7, baseFare: 1600.0),
      'demo-trip-2': _buildSeatMap('demo-trip-2', decks: 2, rows: 4, baseFare: 1250.0),
    };

    _layouts.add(
      const SeatLayoutTemplate(
        id: 'demo-layout-1',
        name: 'Executive 2x2 (28 Seats)',
        totalDecks: 1,
        rows: 7,
        columns: 5,
        layoutCells: [],
      ),
    );
    _vehicles.add(
      VehicleRecord(
        id: 'demo-veh-1',
        registrationPlate: 'DEMO-9800',
        makeModel: 'Volvo 9800 Executive',
        coachClass: 'executive',
        totalSeats: 28,
        seatLayoutId: 'demo-layout-1',
        verificationStatus: 'verified',
        isActive: true,
        photos: photosVolvo,
      ),
    );
    _routes.add(
      const RouteRecord(
        id: 'demo-route-1',
        name: 'Kathmandu → Pokhara Scenic Express',
        originCity: 'Kathmandu',
        destinationCity: 'Pokhara',
        distanceKm: 205,
        estimatedDurationMin: 360,
        stops: stopsKtmPkr,
      ),
    );

    // Pre-seeded confirmed demo booking so "My Trips" & "Live Tracking + Alarm" work immediately!
    _bookings.add(
      BookingRecord(
        id: 'demo-booking-1',
        bookingReference: 'RS-DEMO-8421',
        tripId: 'demo-trip-1',
        routeName: 'Kathmandu → Pokhara Scenic Express',
        originCity: 'Kathmandu',
        destinationCity: 'Pokhara',
        departureTime: now.add(const Duration(hours: 4)),
        operatorName: 'Alpine Executive Coaches',
        vehicleModel: 'Volvo 9800 Executive',
        boardingStopName: 'Kalanki Tourist Bay',
        dropoffStopName: 'Lakeside Tourist Park',
        subtotal: 2000.0,
        serviceFee: 100.0,
        taxAmount: 160.0,
        totalAmount: 2260.0,
        currency: 'NPR',
        status: 'confirmed',
        qrToken: 'RS-DEMO-8421-VERIFIED',
        whatsappOptIn: true,
        whatsappPhone: '+9779800000001',
        alarmEnabled: true,
        alarmRadiusKm: 2.0,
        alarmAreaName: 'Kurintar Riverside Hub (Kurintar)',
        passengers: const [
          BookingPassenger(
            id: 'dp-1',
            seatCode: '1A',
            fullName: 'Demo Traveler',
            age: 28,
            gender: 'other',
            fareAmount: 2000.0,
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
    );

    _latestTelemetry['demo-trip-1'] = GpsTelemetry(
      tripId: 'demo-trip-1',
      latitude: 27.7210,
      longitude: 85.1500,
      speedKmh: 56,
      heading: 275,
      recordedAt: now,
    );

    _auditLogs.add(
      AuditLogEntry(
        id: 'demo-audit-1',
        actorRole: 'admin',
        action: 'operator_verified',
        resourceType: 'operator',
        resourceId: 'demo-op-1',
        details: const {'mode': 'demo'},
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    );
  }

  TripSeatMapResponse _buildSeatMap(
    String tripId, {
    required int decks,
    required int rows,
    required double baseFare,
  }) {
    final seats = <TripSeat>[];
    for (var d = 1; d <= decks; d++) {
      for (var r = 0; r < rows; r++) {
        final prefix = decks > 1 ? (d == 1 ? 'L' : 'U') : '';
        final rowNum = r + 1;
        final isVip = r == 0;
        final seatType = decks > 1 && d == 2
            ? 'sleeper'
            : (isVip ? 'vip' : 'recliner');
        final mult = isVip ? 1.25 : (seatType == 'sleeper' ? 1.35 : 1.0);
        final fare = double.parse((baseFare * mult).toStringAsFixed(2));
        final bookedDemo = (r == 0 && d == 1);

        seats.addAll([
          TripSeat(
            id: '$tripId-$d-$r-0',
            seatCode: '$prefix${rowNum}A',
            deck: d,
            rowIdx: r,
            colIdx: 0,
            seatType: seatType,
            fare: fare,
            status: bookedDemo ? SeatStatus.booked : SeatStatus.available,
          ),
          TripSeat(
            id: '$tripId-$d-$r-1',
            seatCode: '$prefix${rowNum}B',
            deck: d,
            rowIdx: r,
            colIdx: 1,
            seatType: seatType,
            fare: fare,
            status: (r == 2 && d == 1) ? SeatStatus.held : SeatStatus.available,
          ),
          TripSeat(
            id: '$tripId-$d-$r-2',
            seatCode: '',
            deck: d,
            rowIdx: r,
            colIdx: 2,
            seatType: 'aisle',
            fare: 0,
            status: SeatStatus.available,
          ),
          TripSeat(
            id: '$tripId-$d-$r-3',
            seatCode: '$prefix${rowNum}C',
            deck: d,
            rowIdx: r,
            colIdx: 3,
            seatType: seatType,
            fare: fare,
            status: SeatStatus.available,
          ),
          TripSeat(
            id: '$tripId-$d-$r-4',
            seatCode: '$prefix${rowNum}D',
            deck: d,
            rowIdx: r,
            colIdx: 4,
            seatType: seatType,
            fare: fare,
            status: (r == 1 && d == 1) ? SeatStatus.booked : SeatStatus.available,
          ),
        ]);
      }
    }
    return TripSeatMapResponse(
      tripId: tripId,
      totalDecks: decks,
      rows: rows,
      columns: 5,
      currency: 'NPR',
      seats: seats,
    );
  }

  /// Ensures demo mode has an authenticated demo user matching the active app role.
  void ensureDemoSession(UserRole role) {
    if (sessionController.isAuthenticated &&
        sessionController.user?.role == role) {
      return;
    }
    sessionController.setSession(
      AuthSession(
        accessToken: 'demo-access-token',
        refreshToken: 'demo-refresh-token',
        tokenType: 'bearer',
        user: UserProfile(
          id: 'demo-user-${role.name}',
          email: '${role.name}@demo.rideseat.app',
          fullName: switch (role) {
            UserRole.passenger => 'Demo Traveler',
            UserRole.driver => 'Demo Bus Driver',
            UserRole.operator => 'Alpine Fleet Manager',
            UserRole.admin => 'Platform Admin (Demo)',
          },
          phone: '+9779800000001',
          role: role,
          isActive: true,
          createdAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }

  // ---------------- Auth & Users ----------------
  @override
  Future<AuthSession> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    UserRole role = UserRole.passenger,
    String? companyName,
    String? registrationNumber,
  }) async {
    final session = AuthSession(
      accessToken: 'demo-access-token',
      refreshToken: 'demo-refresh-token',
      tokenType: 'bearer',
      user: UserProfile(
        id: 'demo-user-${Random().nextInt(9999)}',
        email: email,
        fullName: fullName,
        phone: phone ?? '+9779800000001',
        role: role,
        isActive: true,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    sessionController.setSession(session);
    return session;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final lower = email.toLowerCase();
    final role = lower.contains('admin')
        ? UserRole.admin
        : lower.contains('driver')
            ? UserRole.driver
            : lower.contains('operator')
                ? UserRole.operator
                : UserRole.passenger;
    ensureDemoSession(role);
    return sessionController.session!;
  }

  @override
  Future<void> logout() async => sessionController.clear();

  @override
  Future<UserProfile> getMe() async {
    ensureDemoSession(UserRole.passenger);
    return sessionController.user!;
  }

  @override
  Future<UserProfile> updateMe({String? fullName, String? phone}) async {
    ensureDemoSession(UserRole.passenger);
    final cur = sessionController.user!;
    final updated = UserProfile(
      id: cur.id,
      email: cur.email,
      fullName: fullName ?? cur.fullName,
      phone: phone ?? cur.phone,
      role: cur.role,
      isActive: cur.isActive,
      createdAt: cur.createdAt,
    );
    sessionController.updateUser(updated);
    return updated;
  }

  // ---------------- Discovery & Trips ----------------
  @override
  Future<List<String>> getSupportedCities() async =>
      ['Kathmandu', 'Pokhara', 'Chitwan', 'Kurintar', 'Mugling'];

  @override
  Future<List<TripSummary>> searchTrips({
    String? origin,
    String? destination,
    String? date,
    String? coachClass,
  }) async {
    return _trips.where((t) {
      if (origin != null &&
          origin.isNotEmpty &&
          !t.originCity.toLowerCase().contains(origin.toLowerCase())) {
        return false;
      }
      if (destination != null &&
          destination.isNotEmpty &&
          !t.destinationCity
              .toLowerCase()
              .contains(destination.toLowerCase())) {
        return false;
      }
      if (coachClass != null &&
          coachClass.isNotEmpty &&
          t.coachClass.toLowerCase() != coachClass.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<TripDetail> getTripDetail(String tripId) async {
    return _trips.firstWhere((t) => t.id == tripId, orElse: () => _trips.first);
  }

  @override
  Future<TripSeatMapResponse> getTripSeats(String tripId) async {
    return _seatMaps[tripId] ?? _seatMaps.values.first;
  }

  @override
  Future<List<ReviewItem>> getTripReviews(String tripId) async => const [];

  // ---------------- Holds, Bookings & Payments ----------------
  @override
  Future<SeatHold> acquireSeatHold({
    required String tripId,
    required List<String> seatCodes,
  }) async {
    final map = _seatMaps[tripId];
    if (map == null) {
      throw const ApiException(statusCode: 404, message: 'Trip not found');
    }
    final updatedSeats = map.seats.map((s) {
      if (seatCodes.contains(s.seatCode)) {
        if (s.status != SeatStatus.available) {
          throw ApiException(
            statusCode: 409,
            message: 'Seat ${s.seatCode} is not available in demo.',
          );
        }
        return s.copyWith(
          status: SeatStatus.held,
          holdExpiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
          isHeldByCurrentUser: true,
        );
      }
      return s;
    }).toList();

    _seatMaps[tripId] = TripSeatMapResponse(
      tripId: map.tripId,
      totalDecks: map.totalDecks,
      rows: map.rows,
      columns: map.columns,
      currency: map.currency,
      seats: updatedSeats,
    );

    final hold = SeatHold(
      id: 'demo-hold-${DateTime.now().millisecondsSinceEpoch}',
      tripId: tripId,
      seatCodes: seatCodes,
      status: 'active',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    );
    _holds[hold.id] = hold;
    _seatStreamCtrl.add({
      'event': 'seat_held',
      'trip_id': tripId,
      'seat_codes': seatCodes,
      'status': 'held',
    });
    return hold;
  }

  @override
  Future<void> releaseSeatHold(String holdId) async {
    _holds.remove(holdId);
  }

  @override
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
    final hold = _holds[holdId];
    if (hold == null) {
      throw const ApiException(statusCode: 404, message: 'Hold expired');
    }
    final trip = await getTripDetail(hold.tripId);
    final map = await getTripSeats(hold.tripId);
    final bStop = trip.stops.firstWhere((s) => s.id == boardingStopId,
        orElse: () => trip.stops.first);
    final dStop = trip.stops.firstWhere((s) => s.id == dropoffStopId,
        orElse: () => trip.stops.last);

    var subtotal = 0.0;
    final paxModels = <BookingPassenger>[];
    for (final p in passengers) {
      final seat = map.seats.firstWhere((s) => s.seatCode == p.seatCode);
      subtotal += seat.fare;
      paxModels.add(
        BookingPassenger(
          id: 'bp-${Random().nextInt(99999)}',
          seatCode: p.seatCode,
          fullName: p.fullName,
          age: p.age,
          gender: p.gender,
          fareAmount: seat.fare,
        ),
      );
    }
    final fee = double.parse((subtotal * 0.05).toStringAsFixed(2));
    final tax = double.parse((subtotal * 0.08).toStringAsFixed(2));
    final total = double.parse((subtotal + fee + tax).toStringAsFixed(2));

    final booking = BookingRecord(
      id: 'demo-bk-${DateTime.now().millisecondsSinceEpoch}',
      bookingReference: 'RS-${1000 + Random().nextInt(8999)}',
      tripId: trip.id,
      routeName: trip.routeName,
      originCity: trip.originCity,
      destinationCity: trip.destinationCity,
      departureTime: trip.departureTime,
      operatorName: trip.operatorName,
      vehicleModel: trip.vehicleModel,
      boardingStopName: bStop.name,
      dropoffStopName: dStop.name,
      subtotal: subtotal,
      serviceFee: fee,
      taxAmount: tax,
      totalAmount: total,
      currency: trip.currency,
      status: 'pending_payment',
      whatsappOptIn: whatsappOptIn,
      whatsappPhone: whatsappPhone,
      alarmEnabled: alarmEnabled,
      alarmRadiusKm: alarmRadiusKm,
      alarmAreaName: alarmAreaName ?? dStop.name,
      passengers: paxModels,
      createdAt: DateTime.now().toUtc(),
    );
    _bookings.insert(0, booking);
    return booking;
  }

  @override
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
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) {
      throw const ApiException(statusCode: 404, message: 'Booking not found');
    }
    final cur = _bookings[idx];
    final updated = BookingRecord(
      id: cur.id,
      bookingReference: cur.bookingReference,
      tripId: cur.tripId,
      routeName: cur.routeName,
      originCity: cur.originCity,
      destinationCity: cur.destinationCity,
      departureTime: cur.departureTime,
      operatorName: cur.operatorName,
      vehicleModel: cur.vehicleModel,
      boardingStopName: cur.boardingStopName,
      dropoffStopName: cur.dropoffStopName,
      subtotal: cur.subtotal,
      serviceFee: cur.serviceFee,
      taxAmount: cur.taxAmount,
      totalAmount: cur.totalAmount,
      currency: cur.currency,
      status: cur.status,
      qrToken: cur.qrToken,
      whatsappOptIn: whatsappOptIn ?? cur.whatsappOptIn,
      whatsappPhone: whatsappPhone ?? cur.whatsappPhone,
      pickupWhatsappSentAt: cur.pickupWhatsappSentAt,
      alarmEnabled: alarmEnabled ?? cur.alarmEnabled,
      alarmRadiusKm: alarmRadiusKm ?? cur.alarmRadiusKm,
      alarmAreaName: alarmAreaName ?? cur.alarmAreaName,
      dropoffAlarmTriggeredAt:
          alarmEnabled == true ? null : cur.dropoffAlarmTriggeredAt,
      passengers: cur.passengers,
      createdAt: cur.createdAt,
    );
    _bookings[idx] = updated;
    return updated;
  }

  @override
  Future<List<BookingRecord>> listMyBookings() async => List.of(_bookings);

  @override
  Future<BookingRecord> getBooking(String bookingId) async =>
      _bookings.firstWhere((b) => b.id == bookingId);

  @override
  Future<BookingRecord> cancelBooking(String bookingId,
      {String reason = 'Passenger cancelled'}) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    final cur = _bookings[idx];
    final cancelled = BookingRecord(
      id: cur.id,
      bookingReference: cur.bookingReference,
      tripId: cur.tripId,
      routeName: cur.routeName,
      originCity: cur.originCity,
      destinationCity: cur.destinationCity,
      departureTime: cur.departureTime,
      operatorName: cur.operatorName,
      vehicleModel: cur.vehicleModel,
      boardingStopName: cur.boardingStopName,
      dropoffStopName: cur.dropoffStopName,
      subtotal: cur.subtotal,
      serviceFee: cur.serviceFee,
      taxAmount: cur.taxAmount,
      totalAmount: cur.totalAmount,
      currency: cur.currency,
      status: 'cancelled',
      passengers: cur.passengers,
      createdAt: cur.createdAt,
    );
    _bookings[idx] = cancelled;
    _refunds.insert(
      0,
      RefundRecord(
        id: 'demo-ref-${Random().nextInt(999)}',
        bookingId: cur.id,
        amount: cur.totalAmount * 0.9,
        reason: reason,
        status: 'pending',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    return cancelled;
  }

  @override
  Future<PaymentIntentRecord> createPaymentIntent({
    required String bookingId,
    String provider = 'card_gateway',
  }) async {
    final b = await getBooking(bookingId);
    final intent = PaymentIntentRecord(
      id: 'demo-pay-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: bookingId,
      provider: provider,
      providerIntentId: 'pi_demo_${Random().nextInt(99999)}',
      amount: b.totalAmount,
      currency: b.currency,
      status: 'initiated',
      clientChallengeToken: 'demo-hmac-sig',
    );
    _payments[intent.id] = intent;
    return intent;
  }

  @override
  Future<BookingRecord> confirmPayment({
    required String paymentId,
    required String verificationToken,
    required String signature,
  }) async {
    final pay = _payments[paymentId]!;
    final idx = _bookings.indexWhere((b) => b.id == pay.bookingId);
    final cur = _bookings[idx];
    final confirmed = BookingRecord(
      id: cur.id,
      bookingReference: cur.bookingReference,
      tripId: cur.tripId,
      routeName: cur.routeName,
      originCity: cur.originCity,
      destinationCity: cur.destinationCity,
      departureTime: cur.departureTime,
      operatorName: cur.operatorName,
      vehicleModel: cur.vehicleModel,
      boardingStopName: cur.boardingStopName,
      dropoffStopName: cur.dropoffStopName,
      subtotal: cur.subtotal,
      serviceFee: cur.serviceFee,
      taxAmount: cur.taxAmount,
      totalAmount: cur.totalAmount,
      currency: cur.currency,
      status: 'confirmed',
      qrToken: 'RS-${cur.bookingReference}-DEMO',
      whatsappOptIn: cur.whatsappOptIn,
      whatsappPhone: cur.whatsappPhone,
      alarmEnabled: cur.alarmEnabled,
      alarmRadiusKm: cur.alarmRadiusKm,
      alarmAreaName: cur.alarmAreaName,
      passengers: cur.passengers,
      createdAt: cur.createdAt,
    );
    _bookings[idx] = confirmed;

    // Mark booked in demo seat map
    final map = _seatMaps[cur.tripId]!;
    final bookedCodes = cur.passengers.map((p) => p.seatCode).toSet();
    _seatMaps[cur.tripId] = TripSeatMapResponse(
      tripId: map.tripId,
      totalDecks: map.totalDecks,
      rows: map.rows,
      columns: map.columns,
      currency: map.currency,
      seats: map.seats
          .map((s) => bookedCodes.contains(s.seatCode)
              ? s.copyWith(status: SeatStatus.booked)
              : s)
          .toList(),
    );
    _seatStreamCtrl.add({
      'event': 'seat_booked',
      'trip_id': cur.tripId,
      'seat_codes': bookedCodes.toList(),
      'status': 'booked',
    });
    return confirmed;
  }

  // ---------------- Tracking, Reviews & Support ----------------
  @override
  Future<GpsTelemetry> getTripTracking(String tripId) async {
    return _latestTelemetry[tripId] ??
        GpsTelemetry(
          tripId: tripId,
          latitude: 27.7210,
          longitude: 85.1500,
          speedKmh: 56,
          heading: 275,
          recordedAt: DateTime.now().toUtc(),
        );
  }

  /// Demo helper: simulates bus approaching pickup (WhatsApp) or reaching selected area (Alarm)
  void simulatePickupApproach(String tripId, String bookingId) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx >= 0) {
      final cur = _bookings[idx];
      _bookings[idx] = BookingRecord(
        id: cur.id,
        bookingReference: cur.bookingReference,
        tripId: cur.tripId,
        routeName: cur.routeName,
        originCity: cur.originCity,
        destinationCity: cur.destinationCity,
        departureTime: cur.departureTime,
        operatorName: cur.operatorName,
        vehicleModel: cur.vehicleModel,
        boardingStopName: cur.boardingStopName,
        dropoffStopName: cur.dropoffStopName,
        subtotal: cur.subtotal,
        serviceFee: cur.serviceFee,
        taxAmount: cur.taxAmount,
        totalAmount: cur.totalAmount,
        currency: cur.currency,
        status: cur.status,
        qrToken: cur.qrToken,
        whatsappOptIn: cur.whatsappOptIn,
        whatsappPhone: cur.whatsappPhone,
        pickupWhatsappSentAt: DateTime.now().toUtc(),
        alarmEnabled: cur.alarmEnabled,
        alarmRadiusKm: cur.alarmRadiusKm,
        alarmAreaName: cur.alarmAreaName,
        dropoffAlarmTriggeredAt: cur.dropoffAlarmTriggeredAt,
        passengers: cur.passengers,
        createdAt: cur.createdAt,
      );
      _trackingStreamCtrl.add({
        'event': 'pickup_approaching',
        'trip_id': tripId,
        'booking_id': bookingId,
        'stop_name': cur.boardingStopName,
        'distance_km': 1.4,
      });
    }
  }

  void simulateAreaArrivalAlarm(String tripId, String bookingId) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx >= 0) {
      final cur = _bookings[idx];
      _bookings[idx] = BookingRecord(
        id: cur.id,
        bookingReference: cur.bookingReference,
        tripId: cur.tripId,
        routeName: cur.routeName,
        originCity: cur.originCity,
        destinationCity: cur.destinationCity,
        departureTime: cur.departureTime,
        operatorName: cur.operatorName,
        vehicleModel: cur.vehicleModel,
        boardingStopName: cur.boardingStopName,
        dropoffStopName: cur.dropoffStopName,
        subtotal: cur.subtotal,
        serviceFee: cur.serviceFee,
        taxAmount: cur.taxAmount,
        totalAmount: cur.totalAmount,
        currency: cur.currency,
        status: cur.status,
        qrToken: cur.qrToken,
        whatsappOptIn: cur.whatsappOptIn,
        whatsappPhone: cur.whatsappPhone,
        pickupWhatsappSentAt: cur.pickupWhatsappSentAt,
        alarmEnabled: cur.alarmEnabled,
        alarmRadiusKm: cur.alarmRadiusKm,
        alarmAreaName: cur.alarmAreaName,
        dropoffAlarmTriggeredAt: DateTime.now().toUtc(),
        passengers: cur.passengers,
        createdAt: cur.createdAt,
      );
      _trackingStreamCtrl.add({
        'event': 'area_alarm',
        'trip_id': tripId,
        'booking_id': bookingId,
        'area_name': cur.alarmAreaName ?? cur.dropoffStopName,
        'distance_km': 0.8,
        'message':
            'Demo Alarm: Coach entered ${cur.alarmAreaName ?? cur.dropoffStopName} (0.8 km away)!',
      });
    }
  }

  @override
  Future<void> submitReview(
      {required String bookingId, required int rating, String? comment}) async {}

  @override
  Future<SupportTicket> createSupportTicket({
    required String category,
    required String subject,
    required String description,
    String? bookingId,
  }) async {
    final t = SupportTicket(
      id: 'demo-tkt-${Random().nextInt(999)}',
      category: category,
      subject: subject,
      description: description,
      status: 'open',
      createdAt: DateTime.now().toUtc(),
    );
    _tickets.insert(0, t);
    return t;
  }

  @override
  Future<List<SupportTicket>> listSupportTickets() async => List.of(_tickets);

  // ---------------- Operator Endpoints ----------------
  @override
  Future<OperatorDashboardMetrics> getOperatorDashboard() async =>
      OperatorDashboardMetrics(
        activeTripsToday: _trips.length,
        totalBookingsToday: _bookings.length,
        occupancyPercent: 74.5,
        revenueToday: _bookings.fold(0.0, (s, b) => s + b.totalAmount),
        revenueMonth: 4820.0,
        pendingCheckIns: _bookings.where((b) => b.status == 'confirmed').length,
        verificationStatus: 'verified',
      );

  @override
  Future<OperatorProfile> getOperatorProfile() async => _operatorProfile;

  @override
  Future<OperatorProfile> updateOperatorProfile(
          {String? companyName,
          String? contactPhone,
          String? description}) async =>
      _operatorProfile;

  @override
  Future<List<VehicleRecord>> listOperatorVehicles() async =>
      List.of(_vehicles);

  @override
  Future<VehicleRecord> createOperatorVehicle({
    required String registrationPlate,
    required String makeModel,
    required String coachClass,
    required String seatLayoutId,
  }) async {
    final v = VehicleRecord(
      id: 'demo-veh-${Random().nextInt(999)}',
      registrationPlate: registrationPlate,
      makeModel: makeModel,
      coachClass: coachClass,
      totalSeats: 28,
      seatLayoutId: seatLayoutId,
      verificationStatus: 'pending',
      isActive: true,
      photos: const [],
    );
    _vehicles.add(v);
    return v;
  }

  @override
  Future<VehiclePhoto> addVehiclePhoto({
    required String vehicleId,
    required String url,
    required String category,
    String? caption,
    bool isPrimary = false,
  }) async =>
      VehiclePhoto(
        id: 'demo-ph-${Random().nextInt(999)}',
        url: url,
        category: category,
        caption: caption,
        sortOrder: 1,
        isPrimary: isPrimary,
      );

  @override
  Future<List<SeatLayoutTemplate>> listSeatLayouts() async => List.of(_layouts);

  @override
  Future<SeatLayoutTemplate> createSeatLayout({
    required String name,
    required int totalDecks,
    required int rows,
    required int columns,
    required List<Map<String, dynamic>> layoutCells,
  }) async {
    final l = SeatLayoutTemplate(
      id: 'demo-layout-${Random().nextInt(999)}',
      name: name,
      totalDecks: totalDecks,
      rows: rows,
      columns: columns,
      layoutCells: layoutCells,
    );
    _layouts.add(l);
    return l;
  }

  @override
  Future<List<RouteRecord>> listOperatorRoutes() async => List.of(_routes);

  @override
  Future<RouteRecord> createOperatorRoute({
    required String name,
    required String originCity,
    required String destinationCity,
    required double distanceKm,
    required int estimatedDurationMin,
    required List<Map<String, dynamic>> stops,
  }) async =>
      _routes.first;

  @override
  Future<List<TripSummary>> listOperatorTrips() async => List.of(_trips);

  @override
  Future<TripSummary> createOperatorTrip({
    required String routeId,
    required String vehicleId,
    required DateTime departureTime,
    required DateTime arrivalTime,
    required double baseFare,
    String currency = 'NPR',
  }) async =>
      _trips.first;

  @override
  Future<List<ManifestPassenger>> getTripManifest(String tripId) async =>
      _bookings
          .where((b) => b.tripId == tripId && b.isConfirmed)
          .expand((b) => b.passengers.map((p) => ManifestPassenger(
                bookingId: b.id,
                bookingReference: b.bookingReference,
                seatCode: p.seatCode,
                passengerName: p.fullName,
                passengerStatus: b.status,
                boardingStop: b.boardingStopName,
                dropoffStop: b.dropoffStopName,
              )))
          .toList();

  @override
  Future<void> checkInBooking(String bookingId) async {}

  @override
  Future<UserProfile> createDriver({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async =>
      UserProfile(
        id: 'demo-drv-${Random().nextInt(999)}',
        email: email,
        fullName: fullName,
        phone: phone,
        role: UserRole.driver,
        isActive: true,
        createdAt: DateTime.now().toUtc(),
      );

  @override
  Future<void> pushTripGps({
    required String tripId,
    required double latitude,
    required double longitude,
    double speedKmh = 60,
    double heading = 0,
  }) async {
    final tel = GpsTelemetry(
      tripId: tripId,
      latitude: latitude,
      longitude: longitude,
      speedKmh: speedKmh,
      heading: heading,
      recordedAt: DateTime.now().toUtc(),
    );
    _latestTelemetry[tripId] = tel;
    _trackingStreamCtrl.add({
      'trip_id': tripId,
      'latitude': latitude,
      'longitude': longitude,
      'speed_kmh': speedKmh,
      'heading': heading,
      'recorded_at': tel.recordedAt.toIso8601String(),
    });
  }

  // ---------------- Admin Endpoints ----------------
  @override
  Future<AdminDashboardMetrics> getAdminDashboard() async =>
      AdminDashboardMetrics(
        totalGmv: 14820.0,
        totalBookings: 412,
        activeTrips: _trips.length,
        pendingOperatorVerifications: 1,
        pendingVehicleVerifications: 1,
        openDisputes: _tickets.length,
        pendingRefunds: _refunds.length,
      );

  @override
  Future<List<OperatorProfile>> listAdminOperators({String? status}) async =>
      [_operatorProfile];

  @override
  Future<OperatorProfile> verifyOperator(
          {required String operatorId,
          required String status,
          String? notes}) async =>
      _operatorProfile;

  @override
  Future<List<VehicleRecord>> listAdminVehicles({String? status}) async =>
      List.of(_vehicles);

  @override
  Future<VehicleRecord> verifyVehicle(
          {required String vehicleId, required String status}) async =>
      _vehicles.first;

  @override
  Future<List<UserProfile>> listAdminUsers() async => [
        UserProfile(
          id: 'demo-u1',
          email: 'passenger@demo.rideseat.app',
          fullName: 'Demo Traveler',
          role: UserRole.passenger,
          isActive: true,
          createdAt: DateTime.now().toUtc(),
        ),
      ];

  @override
  Future<UserProfile> updateAdminUserStatus(
          {required String userId, required bool isActive}) async =>
      (await listAdminUsers()).first;

  @override
  Future<List<BookingRecord>> listAdminBookings() async => List.of(_bookings);

  @override
  Future<List<RefundRecord>> listRefunds() async => List.of(_refunds);

  @override
  Future<RefundRecord> processRefund(
          {required String refundId, required String status}) async =>
      _refunds.first;

  @override
  Future<List<SupportTicket>> listAdminDisputes() async => List.of(_tickets);

  @override
  Future<SupportTicket> resolveDispute(
          {required String ticketId,
          required String status,
          required String resolutionNotes}) async =>
      _tickets.first;

  @override
  Future<List<AuditLogEntry>> listAuditLogs() async => List.of(_auditLogs);
}
