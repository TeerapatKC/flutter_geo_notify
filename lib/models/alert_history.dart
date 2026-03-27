enum AlertType { enter, exit }

class AlertHistory {
  final String id;
  final String zoneId;
  final String zoneName;
  final AlertType type;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final bool notificationSent;
  final String? error;

  AlertHistory({
    required this.id,
    required this.zoneId,
    required this.zoneName,
    required this.type,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.notificationSent,
    this.error,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'zoneId': zoneId,
        'zoneName': zoneName,
        'type': type.name,
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'notificationSent': notificationSent,
        'error': error,
      };

  factory AlertHistory.fromJson(Map<String, dynamic> json) => AlertHistory(
        id: json['id'],
        zoneId: json['zoneId'],
        zoneName: json['zoneName'],
        type: AlertType.values.byName(json['type']),
        timestamp: DateTime.parse(json['timestamp']),
        latitude: json['latitude'],
        longitude: json['longitude'],
        notificationSent: json['notificationSent'],
        error: json['error'],
      );
}
