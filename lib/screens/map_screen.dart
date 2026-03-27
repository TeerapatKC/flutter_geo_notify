import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/geofence_zone.dart';
import '../services/geofence_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'zone_edit_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();
  List<GeofenceZone> _zones = [];
  Position? _currentPos;
  bool _isAddingZone = false;
  bool _isTracking = false;
  bool _isDrawingPolygon = false;
  final List<LatLng> _polygonDraft = [];
  LatLng? _tapPoint;
  final double _newRadius = 200;

  @override
  void initState() {
    super.initState();
    _loadZones();
    _setupTracking();
  }

  Future<void> _loadZones() async {
    final zones = await StorageService.instance.loadZones();
    setState(() => _zones = zones);
  }

  Future<void> _setupTracking() async {
    final hasPermission = await GeofenceService.instance.requestPermission();
    if (!hasPermission) return;

    final pos = await GeofenceService.instance.getCurrentPosition();
    if (pos != null && mounted) {
      setState(() => _currentPos = pos);
      _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
    }

    GeofenceService.instance.positionStream.listen((pos) {
      if (mounted) setState(() => _currentPos = pos);
    });
  }

  void _toggleTracking() {
    setState(() => _isTracking = !_isTracking);
    if (_isTracking) {
      GeofenceService.instance.start();
    } else {
      GeofenceService.instance.stop();
    }
  }

  void _onMapTap(TapPosition tap, LatLng point) {
    if (_isAddingZone) {
      setState(() => _tapPoint = point);
      _showAddZoneDialog(point);
    } else if (_isDrawingPolygon) {
      setState(() => _polygonDraft.add(point));
    }
  }

  Future<void> _showAddZoneDialog(LatLng point) async {
    final zone = GeofenceZone(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'พื้นที่ ${_zones.length + 1}',
      latitude: point.latitude,
      longitude: point.longitude,
      radius: _newRadius,
    );

    final saved = await showModalBottomSheet<GeofenceZone>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ZoneEditSheet(zone: zone, isNew: true),
    );

    if (saved != null) {
      _zones.add(saved);
      await StorageService.instance.saveZones(_zones);
      setState(() {
        _tapPoint = null;
        _isAddingZone = false;
      });
    } else {
      setState(() => _tapPoint = null);
    }
  }

  Future<void> _editZone(GeofenceZone staleZone) async {
    // Always reload from storage so edits from other screens are reflected
    final freshZones = await StorageService.instance.loadZones();
    if (mounted) setState(() => _zones = freshZones);
    if (!mounted) return;
    final zone = freshZones.firstWhere(
      (z) => z.id == staleZone.id,
      orElse: () => staleZone,
    );

    final updated = await showModalBottomSheet<GeofenceZone>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ZoneEditSheet(zone: zone, isNew: false),
    );

    if (updated == null) {
      // dismissed by tapping outside — no change
    } else if (updated.id == '__deleted__') {
      // Delete
      _zones.removeWhere((z) => z.id == zone.id);
    } else {
      final idx = _zones.indexWhere((z) => z.id == zone.id);
      if (idx >= 0) _zones[idx] = updated;
      GeofenceService.instance.reEvaluateZone(updated);
    }
    await StorageService.instance.saveZones(_zones);
    setState(() {});
  }

  LatLng _polygonCentroid(List<LatLng> pts) {
    double lat = 0, lng = 0;
    for (final p in pts) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / pts.length, lng / pts.length);
  }

  Future<void> _finishPolygon() async {
    if (_polygonDraft.length < 3) return;
    final centroid = _polygonCentroid(_polygonDraft);
    final zone = GeofenceZone(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'พื้นที่ ${_zones.length + 1}',
      latitude: centroid.latitude,
      longitude: centroid.longitude,
      radius: 0,
      zoneType: ZoneType.polygon,
      polygonPoints: _polygonDraft
          .map((p) => LatLngPoint(p.latitude, p.longitude))
          .toList(),
    );
    final saved = await showModalBottomSheet<GeofenceZone>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ZoneEditSheet(zone: zone, isNew: true),
    );
    if (saved != null) {
      _zones.add(saved);
      await StorageService.instance.saveZones(_zones);
      if (mounted) {
        setState(() {
          _polygonDraft.clear();
          _isDrawingPolygon = false;
        });
      }
    }
  }

  List<CircleMarker> get _circleMarkers => _zones
      .where((z) => !z.isPolygon)
      .map((zone) => CircleMarker(
            point: LatLng(zone.latitude, zone.longitude),
            radius: zone.radius,
            useRadiusInMeter: true,
            color: _zoneColor(zone.color)
                .withValues(alpha: zone.isActive ? 0.12 : 0.05),
            borderColor: _zoneColor(zone.color)
                .withValues(alpha: zone.isActive ? 0.7 : 0.3),
            borderStrokeWidth: 1.5,
          ))
      .toList();

  Color _zoneColor(String hex) {
    try {
      return Color(int.parse(hex.replaceAll('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPos != null
                  ? LatLng(_currentPos!.latitude, _currentPos!.longitude)
                  : const LatLng(13.7563, 100.5018), // Bangkok default
              initialZoom: 14,
              onTap: _onMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.flutter_geo_notify',
                maxZoom: 19,
              ),
              PolygonLayer(
                polygons: _zones
                    .where((z) => z.isPolygon && z.polygonPoints.length >= 3)
                    .map((zone) {
                  final color = _zoneColor(zone.color);
                  return Polygon(
                    points: zone.polygonPoints
                        .map((p) => LatLng(p.lat, p.lng))
                        .toList(),
                    color: color.withValues(alpha: zone.isActive ? 0.12 : 0.05),
                    borderColor:
                        color.withValues(alpha: zone.isActive ? 0.7 : 0.3),
                    borderStrokeWidth: 1.5,
                  );
                }).toList(),
              ),
              CircleLayer(circles: _circleMarkers),
              if (_polygonDraft.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [..._polygonDraft, _polygonDraft.first],
                      color: AppTheme.primary.withValues(alpha: 0.8),
                      strokeWidth: 2,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Polygon draft points
                  ..._polygonDraft.map((p) => Marker(
                        point: p,
                        width: 14,
                        height: 14,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.primary,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      )),
                  // Zone center markers
                  ..._zones.map((zone) => Marker(
                        point: LatLng(zone.latitude, zone.longitude),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _editZone(zone),
                          child: _ZoneMarker(zone: zone),
                        ),
                      )),
                  // Current position
                  if (_currentPos != null)
                    Marker(
                      point:
                          LatLng(_currentPos!.latitude, _currentPos!.longitude),
                      width: 20,
                      height: 20,
                      child: const _CurrentPositionMarker(),
                    ),
                  // Tap preview
                  if (_tapPoint != null)
                    Marker(
                      point: _tapPoint!,
                      width: 20,
                      height: 20,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.primary.withValues(alpha: 0.5),
                          border: Border.all(color: AppTheme.primary, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Circle add mode banner
          if (_isAddingZone)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.foreground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.touch_app, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'แตะบนแผนที่เพื่อวางพื้นที่',
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() {
                        _isAddingZone = false;
                        _tapPoint = null;
                      }),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 18),
                    ),
                  ],
                ),
              ),
            ),

          // Polygon drawing banner
          if (_isDrawingPolygon)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.foreground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.polyline, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_polygonDraft.length} จุด'
                        '${_polygonDraft.length < 3 ? ' (ต้องการ ≥ 3)' : ''}',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                    if (_polygonDraft.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() => _polygonDraft.removeLast()),
                        child: const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child:
                              Icon(Icons.undo, color: Colors.white, size: 18),
                        ),
                      ),
                    if (_polygonDraft.length >= 3)
                      GestureDetector(
                        onTap: _finishPolygon,
                        child: const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: Text(
                            'บันทึก',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    GestureDetector(
                      onTap: () => setState(() {
                        _isDrawingPolygon = false;
                        _polygonDraft.clear();
                      }),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 18),
                    ),
                  ],
                ),
              ),
            ),

          // Controls
          Positioned(
            bottom: 24,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Add / cancel zone buttons
                if (_isDrawingPolygon) ...[
                  _MapFab(
                    icon: Icons.close,
                    label: 'ยกเลิก',
                    onTap: () => setState(() {
                      _isDrawingPolygon = false;
                      _polygonDraft.clear();
                    }),
                  ),
                  const SizedBox(height: 10),
                ] else if (_isAddingZone) ...[
                  _MapFab(
                    icon: Icons.close,
                    label: 'ยกเลิก',
                    onTap: () => setState(() {
                      _isAddingZone = false;
                      _tapPoint = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  _MapFab(
                    icon: Icons.add_location_alt_outlined,
                    label: 'วงกลม',
                    onTap: () => setState(() {
                      _isAddingZone = true;
                      _tapPoint = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  _MapFab(
                    icon: Icons.polyline,
                    label: 'Polygon',
                    onTap: () => setState(() {
                      _isDrawingPolygon = true;
                      _polygonDraft.clear();
                    }),
                  ),
                  const SizedBox(height: 10),
                ],
                // Tracking toggle
                _MapFab(
                  icon: _isTracking ? Icons.location_on : Icons.location_off,
                  label: _isTracking ? 'หยุดติดตาม' : 'เริ่มติดตาม',
                  active: _isTracking,
                  onTap: _toggleTracking,
                ),
                const SizedBox(height: 10),
                // Center on location
                _MapFab(
                  icon: Icons.my_location,
                  label: '',
                  small: true,
                  onTap: () {
                    if (_currentPos != null) {
                      _mapController.move(
                          LatLng(_currentPos!.latitude, _currentPos!.longitude),
                          16);
                    }
                  },
                ),
              ],
            ),
          ),

          // Zone count chip
          if (!_isAddingZone && !_isDrawingPolygon)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: Theme.of(context).colorScheme.outline, width: 1),
                ),
                child: Text(
                  '${_zones.where((z) => z.isActive).length} พื้นที่ใช้งาน',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ZoneMarker extends StatelessWidget {
  final GeofenceZone zone;
  const _ZoneMarker({required this.zone});

  @override
  Widget build(BuildContext context) {
    Color color;
    try {
      color = Color(int.parse(zone.color.replaceAll('#', '0xFF')));
    } catch (_) {
      color = AppTheme.primary;
    }
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: zone.isActive ? color : AppTheme.mutedForeground,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: const Icon(Icons.location_on, color: Colors.white, size: 16),
    );
  }
}

class _CurrentPositionMarker extends StatelessWidget {
  const _CurrentPositionMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
            blurRadius: 8,
            spreadRadius: 2,
          )
        ],
      ),
    );
  }
}

class _MapFab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool small;
  final VoidCallback onTap;

  const _MapFab({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: small
            ? const EdgeInsets.all(10)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppTheme.foreground : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? AppTheme.foreground
                : Theme.of(context).colorScheme.outline,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: active
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface,
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: active
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
