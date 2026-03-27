import 'dart:math';

enum ZoneType { circle, polygon }

class LatLngPoint {
  final double lat;
  final double lng;
  const LatLngPoint(this.lat, this.lng);
  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};
  factory LatLngPoint.fromJson(Map<String, dynamic> j) =>
      LatLngPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());
}

class GeofenceZone {
  final String id;
  String name;
  double latitude; // circle center or polygon centroid
  double longitude;
  double radius; // meters, circle only
  bool isActive;
  bool notifyOnEnter;
  bool notifyOnExit;
  String color;
  DateTime createdAt;
  ZoneType zoneType;
  List<LatLngPoint> polygonPoints;
  String customChatId;
  String customMessage;

  GeofenceZone({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.radius = 200,
    this.isActive = true,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
    this.color = '#18181B',
    DateTime? createdAt,
    this.zoneType = ZoneType.circle,
    List<LatLngPoint>? polygonPoints,
    this.customChatId = '',
    this.customMessage = '',
  })  : createdAt = createdAt ?? DateTime.now(),
        polygonPoints = polygonPoints ?? [];

  bool get isPolygon => zoneType == ZoneType.polygon;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'radius': radius,
        'isActive': isActive,
        'notifyOnEnter': notifyOnEnter,
        'notifyOnExit': notifyOnExit,
        'color': color,
        'createdAt': createdAt.toIso8601String(),
        'zoneType': zoneType.name,
        'polygonPoints': polygonPoints.map((p) => p.toJson()).toList(),
        'customChatId': customChatId,
        'customMessage': customMessage,
      };

  factory GeofenceZone.fromJson(Map<String, dynamic> json) {
    final ztStr = json['zoneType'] as String?;
    final zt = ztStr == 'polygon' ? ZoneType.polygon : ZoneType.circle;
    final pts = (json['polygonPoints'] as List? ?? [])
        .map((e) => LatLngPoint.fromJson(e as Map<String, dynamic>))
        .toList();
    return GeofenceZone(
      id: json['id'],
      name: json['name'],
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radius: (json['radius'] as num).toDouble(),
      isActive: json['isActive'] ?? true,
      notifyOnEnter: json['notifyOnEnter'] ?? true,
      notifyOnExit: json['notifyOnExit'] ?? true,
      color: json['color'] ?? '#18181B',
      createdAt: DateTime.parse(json['createdAt']),
      zoneType: zt,
      polygonPoints: pts,
      customChatId: json['customChatId'] as String? ?? '',
      customMessage: json['customMessage'] as String? ?? '',
    );
  }

  bool containsLocation(double lat, double lng) {
    if (zoneType == ZoneType.polygon && polygonPoints.length >= 3) {
      return _pointInPolygon(lat, lng, polygonPoints);
    }
    return _haversineDistance(latitude, longitude, lat, lng) <= radius;
  }

  /// Ray-casting algorithm for point-in-polygon
  static bool _pointInPolygon(double lat, double lng, List<LatLngPoint> pts) {
    bool inside = false;
    int j = pts.length - 1;
    for (int i = 0; i < pts.length; i++) {
      final xi = pts[i].lng, yi = pts[i].lat;
      final xj = pts[j].lng, yj = pts[j].lat;
      if ((yi > lat) != (yj > lat) &&
          lng < (xj - xi) * (lat - yi) / (yj - yi) + xi) {
        inside = !inside;
      }
      j = i;
    }
    return inside;
  }

  static double _haversineDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    return R * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  static double _toRad(double deg) => deg * pi / 180;

  GeofenceZone copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    double? radius,
    bool? isActive,
    bool? notifyOnEnter,
    bool? notifyOnExit,
    String? color,
    ZoneType? zoneType,
    List<LatLngPoint>? polygonPoints,
    String? customChatId,
    String? customMessage,
  }) =>
      GeofenceZone(
        id: id ?? this.id,
        name: name ?? this.name,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        radius: radius ?? this.radius,
        isActive: isActive ?? this.isActive,
        notifyOnEnter: notifyOnEnter ?? this.notifyOnEnter,
        notifyOnExit: notifyOnExit ?? this.notifyOnExit,
        color: color ?? this.color,
        createdAt: createdAt,
        zoneType: zoneType ?? this.zoneType,
        polygonPoints: polygonPoints ?? this.polygonPoints,
        customChatId: customChatId ?? this.customChatId,
        customMessage: customMessage ?? this.customMessage,
      );
}
