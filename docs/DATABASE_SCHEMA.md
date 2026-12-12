# RideSeat — Database Schema (PostgreSQL + PostGIS)

All primary keys use UUIDs (`uuid.UUID`). Timestamps are timezone-aware UTC (`TIMESTAMPTZ`).

## Core Tables

### 1. `users`
- `id` (UUID PK)
- `email` (VARCHAR UNIQUE, indexed)
- `phone` (VARCHAR UNIQUE, nullable)
- `full_name` (VARCHAR)
- `password_hash` (VARCHAR)
- `role` (ENUM: `passenger`, `operator`, `admin`)
- `is_active` (BOOLEAN)
- `created_at`, `updated_at`

### 2. `refresh_tokens`
- `id` (UUID PK), `user_id` (FK -> `users.id`), `token_hash` (VARCHAR UNIQUE), `expires_at` (TIMESTAMPTZ), `revoked_at` (TIMESTAMPTZ nullable)

### 3. `operators`
- `id` (UUID PK), `owner_user_id` (FK -> `users.id`)
- `company_name`, `registration_number`, `contact_email`, `contact_phone`, `description`
- `verification_status` (ENUM: `pending`, `verified`, `rejected`, `suspended`)
- `verified_at`, `verification_notes`
- `rating_avg` (NUMERIC(3,2)), `total_reviews` (INT)

### 4. `amenities` & `vehicle_amenities`
- `amenities`: `id` (UUID PK), `code` (UNIQUE: `wifi`, `ac`, `usb`, `restroom`, `sleeper`, `recliner`, `entertainment`, `blanket`, `water`), `label`, `icon_name`
- `vehicle_amenities`: composite PK (`vehicle_id`, `amenity_id`)

### 5. `seat_layouts`
- `id` (UUID PK), `operator_id` (FK -> `operators.id`)
- `name` (VARCHAR), `total_decks` (INT: 1 or 2), `rows` (INT), `columns` (INT)
- `layout_json` (JSONB): array of cell definitions (`deck`, `row`, `col`, `seat_code`, `seat_type`: `standard|recliner|sleeper|vip|driver|aisle|empty`, `price_multiplier`)

### 6. `vehicles` & `vehicle_photos`
- `vehicles`: `id` (UUID PK), `operator_id` (FK), `seat_layout_id` (FK), `registration_plate` (UNIQUE), `make_model`, `coach_class` (`standard|executive|sleeper|luxury`), `total_seats`, `verification_status` (`pending|verified|rejected`), `is_active`
- `vehicle_photos`: `id` (UUID PK), `vehicle_id` (FK), `url` (TEXT), `caption`, `category` (`exterior|interior|seat|legroom|luggage|washroom`), `sort_order` (INT), `is_primary` (BOOLEAN)

### 7. `routes` & `stops`
- `routes`: `id` (UUID PK), `operator_id` (FK), `name`, `origin_city`, `destination_city`, `distance_km`, `estimated_duration_min`, `is_active`
- `stops`: `id` (UUID PK), `route_id` (FK), `name`, `city`, `address`, `sequence_order` (INT), `offset_minutes` (INT), `latitude` (DOUBLE), `longitude` (DOUBLE), `location` (PostGIS `GEOMETRY(POINT, 4326)` in PostgreSQL)

### 8. `trips` & `trip_seats`
- `trips`: `id` (UUID PK), `route_id` (FK), `vehicle_id` (FK), `operator_id` (FK), `departure_time` (TIMESTAMPTZ), `arrival_time` (TIMESTAMPTZ), `base_fare` (NUMERIC(10,2)), `currency` (VARCHAR(3) default `'USD'`), `status` (`scheduled|boarding|in_transit|completed|cancelled`)
- `trip_seats`: `id` (UUID PK), `trip_id` (FK), `seat_code` (VARCHAR), `deck` (INT), `row_idx` (INT), `col_idx` (INT), `seat_type` (VARCHAR), `fare` (NUMERIC(10,2)), `status` (`available|held|booked|blocked`), `held_by_hold_id` (UUID nullable), `hold_expires_at` (TIMESTAMPTZ nullable), `booking_id` (UUID nullable), `version` (INT default 1). Unique constraint on `(trip_id, seat_code)`.

### 9. `seat_holds`
- `id` (UUID PK), `trip_id` (FK), `user_id` (FK), `seat_codes` (JSONB), `status` (`active|converted|expired|released`), `expires_at` (TIMESTAMPTZ), `created_at`

### 10. `bookings` & `booking_passengers`
- `bookings`: `id` (UUID PK), `booking_reference` (VARCHAR UNIQUE), `trip_id` (FK), `user_id` (FK), `hold_id` (FK nullable), `boarding_stop_id` (FK -> `stops.id`), `dropoff_stop_id` (FK -> `stops.id`), `subtotal`, `service_fee`, `tax_amount`, `total_amount`, `currency`, `status` (`pending_payment|confirmed|checked_in|completed|cancelled|expired`), `qr_token` (VARCHAR), `created_at`
- `booking_passengers`: `id` (UUID PK), `booking_id` (FK), `seat_code`, `full_name`, `age` (INT), `gender`, `id_document_last4`, `fare_amount`

### 11. `payments` & `refunds`
- `payments`: `id` (UUID PK), `booking_id` (FK), `user_id` (FK), `provider` (`stripe|esewa|khalti|card_gateway`), `provider_intent_id` (VARCHAR UNIQUE), `amount`, `currency`, `status` (`initiated|requires_action|verified|failed|refunded`), `verified_at`, `raw_verification_payload` (JSONB)
- `refunds`: `id` (UUID PK), `booking_id` (FK), `payment_id` (FK), `amount`, `reason`, `status` (`pending|approved|processed|rejected`), `processed_by_admin_id` (UUID nullable), `processed_at`

### 12. `notifications`, `gps_telemetry`, `reviews`, `support_tickets`, `audit_logs`
- `notifications`: `id`, `user_id`, `title`, `body`, `channel` (`push|in_app|email`), `status` (`queued|sent|read`), `metadata_json`, `created_at`
- `gps_telemetry`: `id`, `trip_id`, `latitude`, `longitude`, `location` (PostGIS Point), `speed_kmh`, `heading`, `recorded_at`
- `reviews`: `id`, `trip_id`, `booking_id` (UNIQUE per booking), `operator_id`, `user_id`, `rating` (1..5), `comment`, `created_at`
- `support_tickets`: `id`, `user_id`, `booking_id` (nullable), `category` (`refund|delay|vehicle_quality|dispute|other`), `subject`, `description`, `status` (`open|in_review|resolved|closed`), `resolution_notes`, `assigned_admin_id`
- `audit_logs`: `id`, `actor_user_id`, `actor_role`, `action`, `resource_type`, `resource_id`, `details_json`, `ip_address`, `created_at`
