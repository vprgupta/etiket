from datetime import datetime
from typing import Any
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    email: str
    full_name: str
    phone: str | None = None
    role: str
    is_active: bool
    created_at: datetime


class AuthSessionOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: UserOut


class RegisterRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=2, max_length=160)
    phone: str | None = None
    role: str = "passenger"
    company_name: str | None = None
    registration_number: str | None = None


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class RefreshRequest(BaseModel):
    refresh_token: str


class UserUpdateRequest(BaseModel):
    full_name: str | None = None
    phone: str | None = None


class DriverCreateRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=2, max_length=160)
    phone: str | None = None


class AmenityOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    code: str
    label: str
    icon_name: str


class VehiclePhotoIn(BaseModel):
    url: str
    caption: str | None = None
    category: str = "interior"
    sort_order: int = 0
    is_primary: bool = False


class VehiclePhotoOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    url: str
    caption: str | None = None
    category: str
    sort_order: int
    is_primary: bool


class StopIn(BaseModel):
    name: str
    city: str
    address: str | None = None
    sequence_order: int
    offset_minutes: int = 0
    latitude: float
    longitude: float


class StopOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    name: str
    city: str
    address: str | None = None
    sequence_order: int
    offset_minutes: int
    latitude: float
    longitude: float


class TripSummaryOut(BaseModel):
    id: str
    operator_id: str
    operator_name: str
    operator_rating: float | None = None
    reviews_count: int = 0
    operator_verified: bool
    photos_verified: bool = False
    has_sample_photos: bool = False
    vehicle_id: str
    vehicle_model: str
    coach_class: str
    primary_photo_url: str | None = None
    photos: list[VehiclePhotoOut] = []
    amenities: list[AmenityOut] = []
    route_name: str
    origin_city: str
    destination_city: str
    boarding_point: str = ""
    dropoff_point: str = ""
    cancellation_policy: str = "90% refund up to 4 hrs before departure"
    departure_time: datetime
    arrival_time: datetime
    duration_minutes: int
    base_fare: float
    currency: str
    available_seats_count: int
    total_seats_count: int
    status: str


class TripDetailOut(TripSummaryOut):
    stops: list[StopOut] = []


class TripSeatOut(BaseModel):
    id: str
    seat_code: str
    deck: int
    row_idx: int
    col_idx: int
    seat_type: str
    fare: float
    status: str
    hold_expires_at: datetime | None = None
    is_held_by_current_user: bool = False


class TripSeatMapOut(BaseModel):
    trip_id: str
    total_decks: int
    rows: int
    columns: int
    currency: str
    seats: list[TripSeatOut]


class SeatHoldCreateRequest(BaseModel):
    trip_id: str
    seat_codes: list[str] = Field(min_length=1, max_length=6)


class SeatHoldOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    trip_id: str
    seat_codes: list[str]
    status: str
    expires_at: datetime


class PassengerIn(BaseModel):
    seat_code: str
    full_name: str = Field(min_length=2, max_length=160)
    age: int = Field(ge=1, le=120)
    gender: str = "other"
    id_document_last4: str | None = None


class BookingCreateRequest(BaseModel):
    hold_id: str
    boarding_stop_id: str
    dropoff_stop_id: str
    passengers: list[PassengerIn] = Field(min_length=1, max_length=6)
    whatsapp_opt_in: bool = True
    whatsapp_phone: str | None = None
    alarm_enabled: bool = True
    alarm_radius_km: float = Field(default=2.0, ge=0.2, le=25.0)
    alarm_area_name: str | None = None
    alarm_latitude: float | None = None
    alarm_longitude: float | None = None


class BookingAlertUpdateRequest(BaseModel):
    whatsapp_opt_in: bool | None = None
    whatsapp_phone: str | None = None
    alarm_enabled: bool | None = None
    alarm_radius_km: float | None = Field(default=None, ge=0.2, le=25.0)
    alarm_area_name: str | None = None
    alarm_latitude: float | None = None
    alarm_longitude: float | None = None


class BookingPassengerOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    seat_code: str
    full_name: str
    age: int
    gender: str
    fare_amount: float


class BookingOut(BaseModel):
    id: str
    booking_reference: str
    trip_id: str
    route_name: str
    origin_city: str
    destination_city: str
    departure_time: datetime
    operator_name: str
    vehicle_model: str
    boarding_stop_name: str
    dropoff_stop_name: str
    subtotal: float
    service_fee: float
    tax_amount: float
    total_amount: float
    currency: str
    status: str
    qr_token: str | None = None
    whatsapp_opt_in: bool = True
    whatsapp_phone: str | None = None
    pickup_whatsapp_sent_at: datetime | None = None
    alarm_enabled: bool = True
    alarm_radius_km: float = 2.0
    alarm_area_name: str | None = None
    dropoff_alarm_triggered_at: datetime | None = None
    passengers: list[BookingPassengerOut] = []
    created_at: datetime


class CancelBookingRequest(BaseModel):
    reason: str = "Passenger cancelled"


class PaymentIntentRequest(BaseModel):
    booking_id: str
    provider: str = "card_gateway"


class PaymentIntentOut(BaseModel):
    id: str
    booking_id: str
    provider: str
    provider_intent_id: str
    amount: float
    currency: str
    status: str
    client_challenge_token: str | None = None


class PaymentConfirmRequest(BaseModel):
    verification_token: str
    signature: str


class GpsTelemetryIn(BaseModel):
    latitude: float
    longitude: float
    speed_kmh: float = 0.0
    heading: float = 0.0


class GpsTelemetryOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    trip_id: str
    latitude: float
    longitude: float
    speed_kmh: float
    heading: float
    recorded_at: datetime


class ReviewCreateRequest(BaseModel):
    booking_id: str
    rating: int = Field(ge=1, le=5)
    comment: str | None = None


class ReviewOut(BaseModel):
    id: str
    author_name: str
    rating: int
    comment: str | None = None
    created_at: datetime


class SupportTicketCreateRequest(BaseModel):
    category: str
    subject: str = Field(min_length=3, max_length=200)
    description: str = Field(min_length=5)
    booking_id: str | None = None


class SupportTicketOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    category: str
    subject: str
    description: str
    status: str
    resolution_notes: str | None = None
    created_at: datetime


class OperatorProfileOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    company_name: str
    registration_number: str
    contact_email: str
    contact_phone: str
    description: str | None = None
    verification_status: str
    rating_avg: float
    total_reviews: int


class OperatorProfileUpdate(BaseModel):
    company_name: str | None = None
    contact_phone: str | None = None
    description: str | None = None


class OperatorDashboardOut(BaseModel):
    active_trips_today: int
    total_bookings_today: int
    occupancy_percent: float
    revenue_today: float
    revenue_month: float
    pending_check_ins: int
    verification_status: str


class SeatLayoutCreateRequest(BaseModel):
    name: str
    total_decks: int = Field(ge=1, le=2, default=1)
    rows: int = Field(ge=1, le=20)
    columns: int = Field(ge=1, le=7)
    layout_json: list[dict[str, Any]]


class SeatLayoutOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    name: str
    total_decks: int
    rows: int
    columns: int
    layout_json: list[dict[str, Any]]


class VehicleCreateRequest(BaseModel):
    registration_plate: str
    make_model: str
    coach_class: str = "executive"
    seat_layout_id: str
    amenity_codes: list[str] = []


class VehicleOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    registration_plate: str
    make_model: str
    coach_class: str
    total_seats: int
    seat_layout_id: str
    verification_status: str
    is_active: bool
    photos: list[VehiclePhotoOut] = []


class RouteCreateRequest(BaseModel):
    name: str
    origin_city: str
    destination_city: str
    distance_km: float
    estimated_duration_min: int
    stops: list[StopIn] = Field(min_length=2)


class RouteOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    name: str
    origin_city: str
    destination_city: str
    distance_km: float
    estimated_duration_min: int
    stops: list[StopOut] = []


class TripCreateRequest(BaseModel):
    route_id: str
    vehicle_id: str
    departure_time: datetime
    arrival_time: datetime
    base_fare: float = Field(gt=0)
    currency: str = "NPR"


class ManifestPassengerOut(BaseModel):
    booking_id: str
    booking_reference: str
    seat_code: str
    passenger_name: str
    booking_status: str
    boarding_stop: str
    dropoff_stop: str


class AdminDashboardOut(BaseModel):
    total_gmv: float
    total_bookings: int
    active_trips: int
    pending_operator_verifications: int
    pending_vehicle_verifications: int
    open_disputes: int
    pending_refunds: int


class VerifyDecisionRequest(BaseModel):
    status: str
    notes: str | None = None


class AdminUserUpdateRequest(BaseModel):
    is_active: bool


class RefundOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    booking_id: str
    amount: float
    reason: str
    status: str
    created_at: datetime


class DisputeResolveRequest(BaseModel):
    status: str
    resolution_notes: str


class AuditLogOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    actor_role: str
    action: str
    resource_type: str
    resource_id: str
    details_json: dict[str, Any]
    created_at: datetime
