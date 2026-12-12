class SeatHold {
  final String id;
  final String tripId;
  final List<String> seatCodes;
  final String status;
  final DateTime expiresAt;

  const SeatHold({
    required this.id,
    required this.tripId,
    required this.seatCodes,
    required this.status,
    required this.expiresAt,
  });

  factory SeatHold.fromJson(Map<String, dynamic> json) => SeatHold(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        seatCodes: (json['seat_codes'] as List<dynamic>).cast<String>(),
        status: json['status'] as String,
        expiresAt: DateTime.parse(json['expires_at'] as String),
      );
}

class PassengerInput {
  final String seatCode;
  final String fullName;
  final int age;
  final String gender;
  final String? idDocumentLast4;

  const PassengerInput({
    required this.seatCode,
    required this.fullName,
    required this.age,
    required this.gender,
    this.idDocumentLast4,
  });

  Map<String, dynamic> toJson() => {
        'seat_code': seatCode,
        'full_name': fullName,
        'age': age,
        'gender': gender,
        if (idDocumentLast4 != null && idDocumentLast4!.isNotEmpty)
          'id_document_last4': idDocumentLast4,
      };
}

class BookingPassenger {
  final String id;
  final String seatCode;
  final String fullName;
  final int age;
  final String gender;
  final double fareAmount;

  const BookingPassenger({
    required this.id,
    required this.seatCode,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.fareAmount,
  });

  factory BookingPassenger.fromJson(Map<String, dynamic> json) =>
      BookingPassenger(
        id: json['id'] as String,
        seatCode: json['seat_code'] as String,
        fullName: json['full_name'] as String,
        age: json['age'] as int,
        gender: json['gender'] as String,
        fareAmount: (json['fare_amount'] as num).toDouble(),
      );
}

class BookingRecord {
  final String id;
  final String bookingReference;
  final String tripId;
  final String routeName;
  final String originCity;
  final String destinationCity;
  final DateTime departureTime;
  final String operatorName;
  final String vehicleModel;
  final String boardingStopName;
  final String dropoffStopName;
  final double subtotal;
  final double serviceFee;
  final double taxAmount;
  final double totalAmount;
  final String currency;
  final String status;
  final String? qrToken;
  final bool whatsappOptIn;
  final String? whatsappPhone;
  final DateTime? pickupWhatsappSentAt;
  final bool alarmEnabled;
  final double alarmRadiusKm;
  final String? alarmAreaName;
  final DateTime? dropoffAlarmTriggeredAt;
  final List<BookingPassenger> passengers;
  final DateTime createdAt;

  const BookingRecord({
    required this.id,
    required this.bookingReference,
    required this.tripId,
    required this.routeName,
    required this.originCity,
    required this.destinationCity,
    required this.departureTime,
    required this.operatorName,
    required this.vehicleModel,
    required this.boardingStopName,
    required this.dropoffStopName,
    required this.subtotal,
    required this.serviceFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.currency,
    required this.status,
    this.qrToken,
    this.whatsappOptIn = true,
    this.whatsappPhone,
    this.pickupWhatsappSentAt,
    this.alarmEnabled = true,
    this.alarmRadiusKm = 2.0,
    this.alarmAreaName,
    this.dropoffAlarmTriggeredAt,
    required this.passengers,
    required this.createdAt,
  });

  bool get isConfirmed => status == 'confirmed' || status == 'checked_in';

  factory BookingRecord.fromJson(Map<String, dynamic> json) => BookingRecord(
        id: json['id'] as String,
        bookingReference: json['booking_reference'] as String,
        tripId: json['trip_id'] as String,
        routeName: json['route_name'] as String? ?? '',
        originCity: json['origin_city'] as String? ?? '',
        destinationCity: json['destination_city'] as String? ?? '',
        departureTime: DateTime.parse(json['departure_time'] as String),
        operatorName: json['operator_name'] as String? ?? '',
        vehicleModel: json['vehicle_model'] as String? ?? '',
        boardingStopName: json['boarding_stop_name'] as String? ?? '',
        dropoffStopName: json['dropoff_stop_name'] as String? ?? '',
        subtotal: (json['subtotal'] as num).toDouble(),
        serviceFee: (json['service_fee'] as num).toDouble(),
        taxAmount: (json['tax_amount'] as num).toDouble(),
        totalAmount: (json['total_amount'] as num).toDouble(),
        currency: json['currency'] as String? ?? 'NPR',
        status: json['status'] as String,
        qrToken: json['qr_token'] as String?,
        whatsappOptIn: json['whatsapp_opt_in'] as bool? ?? true,
        whatsappPhone: json['whatsapp_phone'] as String?,
        pickupWhatsappSentAt: json['pickup_whatsapp_sent_at'] != null
            ? DateTime.parse(json['pickup_whatsapp_sent_at'] as String)
            : null,
        alarmEnabled: json['alarm_enabled'] as bool? ?? true,
        alarmRadiusKm: (json['alarm_radius_km'] as num?)?.toDouble() ?? 2.0,
        alarmAreaName: json['alarm_area_name'] as String?,
        dropoffAlarmTriggeredAt: json['dropoff_alarm_triggered_at'] != null
            ? DateTime.parse(json['dropoff_alarm_triggered_at'] as String)
            : null,
        passengers: (json['passengers'] as List<dynamic>? ?? [])
            .map((e) => BookingPassenger.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class PaymentIntentRecord {
  final String id;
  final String bookingId;
  final String provider;
  final String providerIntentId;
  final double amount;
  final String currency;
  final String status;
  final String? clientChallengeToken;

  const PaymentIntentRecord({
    required this.id,
    required this.bookingId,
    required this.provider,
    required this.providerIntentId,
    required this.amount,
    required this.currency,
    required this.status,
    this.clientChallengeToken,
  });

  factory PaymentIntentRecord.fromJson(Map<String, dynamic> json) =>
      PaymentIntentRecord(
        id: json['id'] as String,
        bookingId: json['booking_id'] as String,
        provider: json['provider'] as String,
        providerIntentId: json['provider_intent_id'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: json['currency'] as String? ?? 'NPR',
        status: json['status'] as String,
        clientChallengeToken: json['client_challenge_token'] as String?,
      );
}

class SupportTicket {
  final String id;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String? resolutionNotes;
  final DateTime createdAt;

  const SupportTicket({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    this.resolutionNotes,
    required this.createdAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) => SupportTicket(
        id: json['id'] as String,
        category: json['category'] as String,
        subject: json['subject'] as String,
        description: json['description'] as String,
        status: json['status'] as String,
        resolutionNotes: json['resolution_notes'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
