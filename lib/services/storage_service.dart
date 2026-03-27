import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/geofence_zone.dart';
import '../models/alert_history.dart';
import '../models/notification_settings.dart';

class StorageService {
  static const _zonesKey = 'geofence_zones_v2';
  static const _historyKey = 'alert_history_v2';
  static const _settingsKey = 'notification_settings_v2';

  static StorageService? _instance;
  static StorageService get instance => _instance ??= StorageService._();
  StorageService._();

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _p async => _prefs ??= await SharedPreferences.getInstance();

  // ─── Zones ───────────────────────────────────────────────────────────────

  Future<List<GeofenceZone>> loadZones() async {
    final prefs = await _p;
    final raw = prefs.getString(_zonesKey);
    if (raw == null) return [];
    try {
      final List list = jsonDecode(raw);
      return list.map((e) => GeofenceZone.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveZones(List<GeofenceZone> zones) async {
    final prefs = await _p;
    await prefs.setString(
        _zonesKey, jsonEncode(zones.map((z) => z.toJson()).toList()));
  }

  // ─── History ─────────────────────────────────────────────────────────────

  Future<List<AlertHistory>> loadHistory() async {
    final prefs = await _p;
    final raw = prefs.getString(_historyKey);
    if (raw == null) return [];
    try {
      final List list = jsonDecode(raw);
      return list.map((e) => AlertHistory.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addHistory(AlertHistory entry) async {
    final history = await loadHistory();
    history.insert(0, entry);
    final trimmed = history.take(300).toList();
    final prefs = await _p;
    await prefs.setString(
        _historyKey, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  Future<void> clearHistory() async {
    final prefs = await _p;
    await prefs.remove(_historyKey);
  }

  // ─── Settings ────────────────────────────────────────────────────────────

  Future<NotificationSettings> loadSettings() async {
    final prefs = await _p;
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return NotificationSettings();
    try {
      return NotificationSettings.fromJson(jsonDecode(raw));
    } catch (_) {
      return NotificationSettings();
    }
  }

  Future<void> saveSettings(NotificationSettings settings) async {
    final prefs = await _p;
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
