import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/alert_history.dart';
import '../models/geofence_zone.dart';
import '../models/notification_settings.dart';

class NotificationService {
  static NotificationService? _instance;
  static NotificationService get instance =>
      _instance ??= NotificationService._();
  NotificationService._();

  // ─── Telegram Bot API ────────────────────────────────────────────────────

  Future<bool> sendTelegramMessage({
    required String botToken,
    required String chatId,
    required String message,
  }) async {
    debugPrint(
        '[Telegram] sendMessage → token="${botToken.length > 10 ? '${botToken.substring(0, 10)}…(len=${botToken.length})' : botToken}" chatId="$chatId"');
    try {
      final response = await http
          .post(
            Uri.parse('https://api.telegram.org/bot$botToken/sendMessage'),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({
              'chat_id': chatId,
              'text': message,
              'parse_mode': 'HTML',
              'disable_web_page_preview': false,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        debugPrint(
            '[Telegram] sendMessage failed: ${response.statusCode} ${response.body}');
      }
      return response.statusCode == 200;
    } catch (e, st) {
      debugPrint('[Telegram] sendMessage exception: $e\n$st');
      return false;
    }
  }

  // ─── Build message ────────────────────────────────────────────────────────

  String buildMessage({
    required GeofenceZone zone,
    required AlertType type,
    required double lat,
    required double lng,
    required NotificationSettings settings,
  }) {
    final isEnter = type == AlertType.enter;
    final emoji = isEnter ? '🟢' : '🔴';
    final action = isEnter ? 'เข้าพื้นที่' : 'ออกจากพื้นที่';
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final date = '${now.day}/${now.month}/${now.year}';

    final buf = StringBuffer();
    buf.writeln('$emoji <b>Geo Noti</b>');
    buf.writeln();
    buf.writeln('📱 <b>${settings.deviceName}</b>');
    buf.writeln('📍 $action: <b>${zone.name}</b>');
    buf.writeln('🕐 $date  $time');

    if (zone.customMessage.isNotEmpty) {
      buf.writeln();
      buf.writeln('💬 ${zone.customMessage}');
    }

    if (settings.includeCoordinates) {
      buf.writeln(
          '🗺️ <code>${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}</code>');
    }

    if (settings.includeMapLink) {
      buf.writeln(
          '🔗 <a href="https://www.openstreetmap.org/?mlat=$lat&mlon=$lng&zoom=17">ดูบนแผนที่</a>');
    }

    return buf.toString().trim();
  }

  // ─── Send alert ───────────────────────────────────────────────────────────

  Future<bool> sendAlert({
    required GeofenceZone zone,
    required AlertType type,
    required double lat,
    required double lng,
    required NotificationSettings settings,
  }) async {
    if (!settings.telegramEnabled || settings.telegramBotToken.isEmpty) {
      return false;
    }

    final effectiveChatId = zone.customChatId;
    if (effectiveChatId.isEmpty) return false;

    final msg = buildMessage(
      zone: zone,
      type: type,
      lat: lat,
      lng: lng,
      settings: settings,
    );

    return sendTelegramMessage(
      botToken: settings.telegramBotToken,
      chatId: effectiveChatId,
      message: msg,
    );
  }

  // ─── Test connection ───────────────────────────────────────────────────────

  Future<bool> testConnection(String botToken, String chatId) async {
    return sendTelegramMessage(
      botToken: botToken,
      chatId: chatId,
      message:
          '✅ <b>เชื่อมต่อสำเร็จ!</b>\n\nระบบ Geofence Alert พร้อมส่งการแจ้งเตือนแล้ว 🎉',
    );
  }

  // ─── Auto-detect Chat ID from getUpdates ─────────────────────────────────

  /// Returns the chat_id of the first message the bot has received, or null.
  /// User must send at least one message to the bot before calling this.
  Future<String?> detectChatId(String botToken) async {
    try {
      final res = await http
          .get(Uri.parse(
              'https://api.telegram.org/bot$botToken/getUpdates?limit=5'))
          .timeout(const Duration(seconds: 8));
      debugPrint('[Telegram] getUpdates: ${res.statusCode} ${res.body}');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final updates = data['result'] as List;
        if (updates.isNotEmpty) {
          final chatId = updates.last['message']?['chat']?['id']?.toString() ??
              updates.last['my_chat_member']?['chat']?['id']?.toString();
          return chatId;
        }
      }
    } catch (e, st) {
      debugPrint('[Telegram] getUpdates exception: $e\n$st');
    }
    return null;
  }

  // ─── Get Bot info (validate token) ────────────────────────────────────────

  Future<String?> getBotName(String botToken) async {
    try {
      final res = await http
          .get(Uri.parse('https://api.telegram.org/bot$botToken/getMe'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['result']['username'];
      } else {
        debugPrint('[Telegram] getMe failed: ${res.statusCode} ${res.body}');
      }
    } catch (e, st) {
      debugPrint('[Telegram] getMe exception: $e\n$st');
    }
    return null;
  }
}
