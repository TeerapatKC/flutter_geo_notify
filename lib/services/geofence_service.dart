import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/alert_history.dart';
import '../models/geofence_zone.dart';
import '../models/notification_settings.dart';
import 'notification_service.dart';
import 'storage_service.dart';

class GeofenceService {
  static GeofenceService? _instance;
  static GeofenceService get instance => _instance ??= GeofenceService._();
  GeofenceService._();

  StreamSubscription<Position>? _positionSub;

  final _positionController = StreamController<Position>.broadcast();
  Stream<Position> get positionStream => _positionController.stream;

  final _alertController = StreamController<AlertHistory>.broadcast();
  Stream<AlertHistory> get alertStream => _alertController.stream;

  Position? _lastPosition;
  Position? get lastPosition => _lastPosition;

  /// zoneId → true if currently inside
  final Map<String, bool> _zoneState = {};

  bool _isRunning = false;
  bool get isRunning => _isRunning;

  // ─── Permissions ──────────────────────────────────────────────────────────

  Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) return false;
    return true;
  }

  // ─── Start / Stop ─────────────────────────────────────────────────────────

  Future<bool> start() async {
    if (_isRunning) return true;
    final ok = await requestPermission();
    if (!ok) return false;

    _isRunning = true;

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // fire every 5m move
      ),
    ).listen(_onPosition, onError: (_) {});

    return true;
  }

  Future<void> stop() async {
    _isRunning = false;
    await _positionSub?.cancel();
    _positionSub = null;
  }

  // ─── Position handler ─────────────────────────────────────────────────────

  Future<void> _onPosition(Position pos) async {
    _lastPosition = pos;
    _positionController.add(pos);

    final zones = await StorageService.instance.loadZones();
    final settings = await StorageService.instance.loadSettings();

    for (final zone in zones.where((z) => z.isActive)) {
      final isInside = zone.containsLocation(pos.latitude, pos.longitude);

      if (!_zoneState.containsKey(zone.id)) {
        // First update for this zone — initialise silently, no alert
        _zoneState[zone.id] = isInside;
        continue;
      }

      final wasInside = _zoneState[zone.id]!;

      if (!wasInside && isInside) {
        // Entered
        _zoneState[zone.id] = true;
        if (settings.sendOnEnter && zone.notifyOnEnter) {
          await _fireAlert(zone, AlertType.enter, pos, settings);
        }
      } else if (wasInside && !isInside) {
        // Exited
        _zoneState[zone.id] = false;
        if (settings.sendOnExit && zone.notifyOnExit) {
          await _fireAlert(zone, AlertType.exit, pos, settings);
        }
      } else {
        _zoneState[zone.id] = isInside;
      }
    }
  }

  Future<void> _fireAlert(
    GeofenceZone zone,
    AlertType type,
    Position pos,
    NotificationSettings settings,
  ) async {
    final sent = await NotificationService.instance.sendAlert(
      zone: zone,
      type: type,
      lat: pos.latitude,
      lng: pos.longitude,
      settings: settings,
    );

    final entry = AlertHistory(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      zoneId: zone.id,
      zoneName: zone.name,
      type: type,
      timestamp: DateTime.now(),
      latitude: pos.latitude,
      longitude: pos.longitude,
      notificationSent: sent,
    );

    await StorageService.instance.addHistory(entry);
    _alertController.add(entry);
  }

  // ─── One-shot position ────────────────────────────────────────────────────

  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    stop();
    _positionController.close();
    _alertController.close();
  }

  // ─── Re-evaluate a single zone against last known position ───────────────
  // Call this after a zone's geometry (radius/polygon) is edited so that
  // enter/exit alerts fire immediately without waiting for a GPS movement.

  Future<void> reEvaluateZone(GeofenceZone zone) async {
    final pos = _lastPosition;
    if (pos == null) return;

    final settings = await StorageService.instance.loadSettings();
    final isInside = zone.containsLocation(pos.latitude, pos.longitude);

    if (!_zoneState.containsKey(zone.id)) {
      _zoneState[zone.id] = isInside;
      return;
    }

    final wasInside = _zoneState[zone.id]!;
    if (!wasInside && isInside) {
      _zoneState[zone.id] = true;
      if (settings.sendOnEnter && zone.notifyOnEnter) {
        await _fireAlert(zone, AlertType.enter, pos, settings);
      }
    } else if (wasInside && !isInside) {
      _zoneState[zone.id] = false;
      if (settings.sendOnExit && zone.notifyOnExit) {
        await _fireAlert(zone, AlertType.exit, pos, settings);
      }
    } else {
      _zoneState[zone.id] = isInside;
    }
  }
}
