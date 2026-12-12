import 'dart:async';
import 'dart:developer' as dev;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';

class LiveTrackingScreen extends StatefulWidget {
  final AppDependencies deps;
  final String tripId;
  final String routeTitle;
  final BookingRecord? booking;

  const LiveTrackingScreen({
    super.key,
    required this.deps,
    required this.tripId,
    required this.routeTitle,
    this.booking,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  GpsTelemetry? _latest;
  BookingRecord? _booking;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  Timer? _alarmPulseTimer;
  bool _alarmRinging = false;
  String? _alarmMessage;
  String? _whatsappNotice;
  bool _loading = true;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
    _loadLatest();
    _connectWs();
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _alarmPulseTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLatest() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final t = await widget.deps.api.getTripTracking(widget.tripId);
      BookingRecord? freshBooking = _booking;
      if (_booking != null) {
        freshBooking = await widget.deps.api.getBooking(_booking!.id);
      }
      if (!mounted) return;
      setState(() {
        _latest = t;
        _booking = freshBooking;
        _loading = false;
      });
      if (freshBooking?.dropoffAlarmTriggeredAt != null && !_alarmRinging) {
        _triggerWakeUpAlarm(
          'Your bus has reached ${freshBooking!.alarmAreaName ?? freshBooking.dropoffStopName}!',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _connectWs() {
    try {
      final stream = widget.deps.demoMode.enabled
          ? widget.deps.demoApi.trackingUpdatesFor(widget.tripId)
          : widget.deps.wsClient.connectTripTracking(widget.tripId);
      _wsSub = stream.listen(
        (event) {
          if (!mounted) return;
          final evtType = event['event'] as String?;
          if (evtType == 'area_alarm') {
            final targetBookingId = event['booking_id'] as String?;
            if (_booking == null || targetBookingId == _booking!.id) {
              _triggerWakeUpAlarm(
                event['message'] as String? ??
                    'Bus reached your selected route area!',
              );
            }
            return;
          }
          if (evtType == 'pickup_approaching') {
            final targetBookingId = event['booking_id'] as String?;
            if (_booking == null || targetBookingId == _booking!.id) {
              setState(() {
                _whatsappNotice =
                    'WhatsApp message triggered: bus is ${event['distance_km']} km from ${event['stop_name']}.';
              });
            }
            return;
          }
          if (event['latitude'] != null) {
            setState(() {
              _latest = GpsTelemetry.fromJson(event);
              _error = null;
            });
          }
        },
        onError: (err, st) {
          dev.log('Live tracking stream error',
              name: 'RideSeatTracking', error: err, stackTrace: st);
        },
      );
    } catch (err, st) {
      dev.log('Live tracking socket setup error',
          name: 'RideSeatTracking', error: err, stackTrace: st);
    }
  }

  void _triggerWakeUpAlarm(String message) {
    if (_alarmRinging) return;
    setState(() {
      _alarmRinging = true;
      _alarmMessage = message;
    });

    _alarmPulseTimer?.cancel();
    _alarmPulseTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
    });
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.notifications_active,
            size: 48, color: RsColors.crimson),
        title: const Text('Arriving at Selected Area!'),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          FilledButton.icon(
            onPressed: () {
              _dismissAlarm();
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.alarm_off),
            label: const Text('Dismiss Alarm'),
          ),
        ],
      ),
    );
  }

  void _dismissAlarm() {
    _alarmPulseTimer?.cancel();
    setState(() => _alarmRinging = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Live Tracking • ${widget.routeTitle}'),
        actions: [
          IconButton(onPressed: _loadLatest, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RsGradientBackground(
        child: ListView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        children: [
          if (_alarmRinging) ...[
            Container(
              padding: const EdgeInsets.all(RsSpacing.lg),
              decoration: BoxDecoration(
                color: RsColors.crimsonSoft,
                borderRadius: BorderRadius.circular(RsRadii.lg),
                border: Border.all(color: RsColors.crimson, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active,
                      color: RsColors.crimson),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _alarmMessage ?? 'Coach reached your selected route area!',
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _dismissAlarm,
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RsSpacing.md),
          ],
          if (_booking != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(RsSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Smart Arrival & Pickup Alerts',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.chat, color: RsColors.emerald),
                      title: const Text('WhatsApp Pickup Alert'),
                      subtitle: Text(
                        _whatsappNotice ??
                            (_booking!.pickupWhatsappSentAt != null
                                ? 'Sent at ${RsFormatters.dateTimeShort(_booking!.pickupWhatsappSentAt!)}'
                                : _booking!.whatsappOptIn
                                    ? 'Armed for ${_booking!.boardingStopName}'
                                    : 'Disabled'),
                      ),
                      trailing: RsStatusBadge(
                        status: _booking!.pickupWhatsappSentAt != null ||
                                _whatsappNotice != null
                            ? 'sent'
                            : (_booking!.whatsappOptIn ? 'armed' : 'off'),
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.alarm, color: RsColors.primary),
                      title: Text(
                          'Area Alarm: ${_booking!.alarmAreaName ?? _booking!.dropoffStopName}'),
                      subtitle: Text(
                          'Triggers within ${_booking!.alarmRadiusKm.toStringAsFixed(1)} km'),
                      trailing: Switch(
                        value: _booking!.alarmEnabled,
                        onChanged: (val) async {
                          final updated =
                              await widget.deps.api.updateBookingAlerts(
                            bookingId: _booking!.id,
                            alarmEnabled: val,
                          );
                          if (mounted) setState(() => _booking = updated);
                        },
                      ),
                    ),
                    if (widget.deps.demoMode.enabled) ...[
                      const Divider(),
                      const Text(
                        'Demo Trigger Controls',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: RsColors.inkMuted),
                      ),
                      const SizedBox(height: 8),
                      RsSecondaryButton(
                        label: 'Simulate Bus Near Pickup (WhatsApp)',
                        icon: Icons.chat_outlined,
                        onPressed: () {
                          widget.deps.demoApi.simulatePickupApproach(
                              widget.tripId, _booking!.id);
                          _loadLatest();
                        },
                      ),
                      const SizedBox(height: 8),
                      RsPrimaryButton(
                        label: 'Simulate Reaching Selected Area (Alarm)',
                        icon: Icons.notifications_active,
                        onPressed: () {
                          widget.deps.demoApi.simulateAreaArrivalAlarm(
                              widget.tripId, _booking!.id);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: RsSpacing.lg),
          ],
          if (_loading)
            const Center(
                child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ))
          else if (_latest == null)
            _error != null && _error!.isOfflineOrNetwork
                ? RsErrorState(
                    isOffline: true,
                    message: _error!.friendlyMessage,
                    onRetry: _loadLatest,
                  )
                : RsEmptyState(
                    icon: Icons.gps_off,
                    title: 'GPS telemetry not active yet',
                    message: _error?.statusCode == 404
                        ? 'Live GPS updates will appear automatically once the driver begins sharing location.'
                        : (_error?.friendlyMessage ??
                            'Live GPS updates appear once the coach driver begins broadcasting location.'),
                    action: RsSecondaryButton(
                      label: 'Refresh Telemetry',
                      onPressed: _loadLatest,
                    ),
                  )
          else ...[
            Container(
              height: 210,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [RsColors.navy900, RsColors.navy800],
                ),
                borderRadius: BorderRadius.circular(RsRadii.xl),
              ),
              padding: const EdgeInsets.all(RsSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.my_location, color: RsColors.sky, size: 46),
                  const SizedBox(height: 12),
                  Text(
                    '${_latest!.latitude.toStringAsFixed(5)}, ${_latest!.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Last ping: ${RsFormatters.dateTimeShort(_latest!.recordedAt)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RsSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: RsMetricCard(
                    label: 'Current Speed',
                    value: '${_latest!.speedKmh.toStringAsFixed(0)} km/h',
                    icon: Icons.speed,
                    accentColor: RsColors.emerald,
                  ),
                ),
                const SizedBox(width: RsSpacing.md),
                Expanded(
                  child: RsMetricCard(
                    label: 'Heading',
                    value: '${_latest!.heading.toStringAsFixed(0)}°',
                    icon: Icons.explore,
                    accentColor: RsColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      ),
    );
  }
}
