import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/operator_deps.dart';

class RoutesAndTripsScreen extends StatefulWidget {
  final OperatorDeps deps;
  final bool driverMode;

  const RoutesAndTripsScreen({
    super.key,
    required this.deps,
    this.driverMode = false,
  });

  @override
  State<RoutesAndTripsScreen> createState() => _RoutesAndTripsScreenState();
}

class _RoutesAndTripsScreenState extends State<RoutesAndTripsScreen> {
  List<TripSummary> _trips = [];
  List<RouteRecord> _routes = [];
  List<VehicleRecord> _vehicles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.driverMode) {
        final trips = await widget.deps.api.listOperatorTrips();
        if (!mounted) return;
        setState(() {
          _trips = trips;
          _loading = false;
        });
      } else {
        final res = await Future.wait([
          widget.deps.api.listOperatorTrips(),
          widget.deps.api.listOperatorRoutes(),
          widget.deps.api.listOperatorVehicles(),
        ]);
        if (!mounted) return;
        setState(() {
          _trips = res[0] as List<TripSummary>;
          _routes = res[1] as List<RouteRecord>;
          _vehicles = res[2] as List<VehicleRecord>;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _scheduleTripDialog() async {
    if (_routes.isEmpty || _vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a route and vehicle first.')),
      );
      return;
    }
    String routeId = _routes.first.id;
    String vehicleId = _vehicles.first.id;
    final fareCtrl = TextEditingController(text: '1600');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Schedule Departure'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: routeId,
              decoration: const InputDecoration(labelText: 'Route'),
              items: _routes
                  .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                  .toList(),
              onChanged: (v) {
                if (v != null) routeId = v;
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: vehicleId,
              decoration: const InputDecoration(labelText: 'Vehicle'),
              items: _vehicles
                  .map((v) => DropdownMenuItem(
                      value: v.id, child: Text(v.registrationPlate)))
                  .toList(),
              onChanged: (v) {
                if (v != null) vehicleId = v;
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: fareCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Base Fare (NPR)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final dep = DateTime.now().toUtc().add(const Duration(hours: 6));
              await widget.deps.api.createOperatorTrip(
                routeId: routeId,
                vehicleId: vehicleId,
                departureTime: dep,
                arrivalTime: dep.add(const Duration(hours: 5)),
                baseFare: double.tryParse(fareCtrl.text.trim()) ?? 25.0,
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Publish Trip'),
          ),
        ],
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.driverMode ? 'Driver Trips & GPS' : 'Schedules & Manifests'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          if (widget.driverMode)
            IconButton(
              onPressed: () => widget.deps.api.logout(),
              icon: const Icon(Icons.logout),
              tooltip: 'Sign Out',
            ),
        ],
      ),
      floatingActionButton: widget.driverMode
          ? null
          : FloatingActionButton.extended(
              onPressed: _scheduleTripDialog,
              icon: const Icon(Icons.add),
              label: const Text('Schedule Trip'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  child: RsErrorBanner(message: _error!, onRetry: _load),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  itemCount: _trips.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: RsSpacing.md),
                  itemBuilder: (_, idx) {
                    final t = _trips[idx];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${t.originCity} → ${t.destinationCity}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${RsFormatters.dateTimeShort(t.departureTime)} • ${t.availableSeatsCount}/${t.totalSeatsCount} open • ${RsFormatters.currency(t.baseFare, currencyCode: t.currency)}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TripManifestScreen(
                              deps: widget.deps,
                              trip: t,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class TripManifestScreen extends StatefulWidget {
  final OperatorDeps deps;
  final TripSummary trip;

  const TripManifestScreen({
    super.key,
    required this.deps,
    required this.trip,
  });

  @override
  State<TripManifestScreen> createState() => _TripManifestScreenState();
}

class _TripManifestScreenState extends State<TripManifestScreen> {
  List<ManifestPassenger> _manifest = [];
  bool _loading = true;

  StreamSubscription<Position>? _gpsSub;
  bool _sharingGps = false;
  Position? _lastPosition;
  int _pingsSent = 0;
  String? _gpsStatus;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await widget.deps.api.getTripManifest(widget.trip.id);
      if (mounted) setState(() => _manifest = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleLivePhoneGps(bool enable) async {
    if (!enable) {
      await _gpsSub?.cancel();
      _gpsSub = null;
      if (mounted) {
        setState(() {
          _sharingGps = false;
          _gpsStatus = 'Live phone GPS sharing stopped.';
        });
      }
      return;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() => _gpsStatus = 'Please turn on phone GPS / Location.');
      }
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() =>
            _gpsStatus = 'Location permission denied. Enable in Settings.');
      }
      return;
    }

    setState(() {
      _sharingGps = true;
      _gpsStatus = 'Acquiring GPS fix from phone...';
    });

    // Send an immediate initial fix, then stream position updates
    try {
      final initial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await _sendPosition(initial);
    } catch (_) {}

    final LocationSettings settings =
        (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            ? AndroidSettings(
                accuracy: LocationAccuracy.high,
                distanceFilter: 15,
                intervalDuration: const Duration(seconds: 5),
                foregroundNotificationConfig: const ForegroundNotificationConfig(
                  notificationTitle: 'RideSeat Live Bus Tracking',
                  notificationText:
                      'Broadcasting trip GPS coordinates to passengers.',
                  enableWakeLock: true,
                ),
              )
            : const LocationSettings(
                accuracy: LocationAccuracy.high,
                distanceFilter: 15,
              );

    _gpsSub?.cancel();
    _gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) => _sendPosition(pos),
      onError: (err) {
        if (mounted) {
          setState(() => _gpsStatus = 'GPS stream error: $err');
        }
      },
    );
  }

  Future<void> _sendPosition(Position pos) async {
    try {
      final speedKmh = (pos.speed >= 0 ? pos.speed * 3.6 : 0.0);
      await widget.deps.api.pushTripGps(
        tripId: widget.trip.id,
        latitude: pos.latitude,
        longitude: pos.longitude,
        speedKmh: speedKmh,
        heading: pos.heading >= 0 ? pos.heading : 0.0,
      );
      if (mounted) {
        setState(() {
          _lastPosition = pos;
          _pingsSent += 1;
          _gpsStatus =
              'Live • ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (${speedKmh.toStringAsFixed(0)} km/h)';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _gpsStatus = 'Sync error (will retry): $e');
      }
    }
  }

  Future<void> _pushGpsDialog() async {
    final latCtrl = TextEditingController(text: '27.6934');
    final lngCtrl = TextEditingController(text: '85.2815');
    final speedCtrl = TextEditingController(text: '58');
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Broadcast Custom GPS Ping'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: latCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Latitude'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: lngCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Longitude'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: speedCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Speed (km/h)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await widget.deps.api.pushTripGps(
                tripId: widget.trip.id,
                latitude: double.tryParse(latCtrl.text.trim()) ?? 27.6934,
                longitude: double.tryParse(lngCtrl.text.trim()) ?? 85.2815,
                speedKmh: double.tryParse(speedCtrl.text.trim()) ?? 55.0,
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Send Ping'),
          ),
        ],
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'GPS telemetry broadcasted & geofence alerts evaluated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Manifest • ${widget.trip.routeName}'),
        actions: [
          IconButton(
            onPressed: _pushGpsDialog,
            icon: const Icon(Icons.edit_location_alt_outlined),
            tooltip: 'Manual GPS Ping',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(RsSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _sharingGps,
                    secondary: Icon(
                      _sharingGps ? Icons.gps_fixed : Icons.gps_not_fixed,
                      color: _sharingGps
                          ? RsColors.signalOrange
                          : RsColors.inkMuted,
                    ),
                    title: const Text(
                      'Share Driver Phone GPS Live',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      _gpsStatus ??
                          'Turn on to stream this phone’s real GPS to passengers & trigger pickup/arrival alerts.',
                    ),
                    onChanged: _toggleLivePhoneGps,
                  ),
                  if (_lastPosition != null) ...[
                    const Divider(),
                    Text(
                      'Pings transmitted: $_pingsSent • Accuracy: ${_lastPosition!.accuracy.toStringAsFixed(0)} m',
                      style: const TextStyle(
                        fontSize: 12,
                        color: RsColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: RsSpacing.lg),
          const RsSectionHeader(title: 'Passenger Boarding Manifest'),
          const SizedBox(height: RsSpacing.sm),
          if (_loading)
            const Center(
                child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ))
          else if (_manifest.isEmpty)
            const RsEmptyState(
              icon: Icons.people_outline,
              title: 'No confirmed passengers yet',
              message:
                  'Confirmed bookings for this trip will appear here for boarding check-in.',
            )
          else
            for (final m in _manifest) ...[
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: RsColors.primarySoft,
                    child: Text(m.seatCode,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: RsColors.volcanic)),
                  ),
                  title: Text(m.passengerName,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${m.bookingReference} • ${m.boardingStop} → ${m.dropoffStop}'),
                  trailing: m.passengerStatus == 'confirmed'
                      ? SizedBox(
                          width: 108,
                          child: FilledButton(
                            onPressed: () async {
                              await widget.deps.api.checkInBooking(m.bookingId);
                              _load();
                            },
                            child: const Text('Check In'),
                          ),
                        )
                      : RsStatusBadge(status: m.passengerStatus),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}
