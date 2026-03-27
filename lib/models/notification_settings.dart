/// Notification settings — Telegram Bot only
class NotificationSettings {
  bool telegramEnabled;
  String telegramBotToken;

  bool sendOnEnter;
  bool sendOnExit;
  bool includeCoordinates;
  bool includeMapLink;
  String deviceName;

  NotificationSettings({
    this.telegramEnabled = false,
    this.telegramBotToken = '',
    this.sendOnEnter = true,
    this.sendOnExit = true,
    this.includeCoordinates = true,
    this.includeMapLink = true,
    this.deviceName = 'My Device',
  });

  Map<String, dynamic> toJson() => {
        'telegramEnabled': telegramEnabled,
        'telegramBotToken': telegramBotToken,
        'sendOnEnter': sendOnEnter,
        'sendOnExit': sendOnExit,
        'includeCoordinates': includeCoordinates,
        'includeMapLink': includeMapLink,
        'deviceName': deviceName,
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) =>
      NotificationSettings(
        telegramEnabled: json['telegramEnabled'] ?? false,
        telegramBotToken: json['telegramBotToken'] ?? '',
        sendOnEnter: json['sendOnEnter'] ?? true,
        sendOnExit: json['sendOnExit'] ?? true,
        includeCoordinates: json['includeCoordinates'] ?? true,
        includeMapLink: json['includeMapLink'] ?? true,
        deviceName: json['deviceName'] ?? 'My Device',
      );

  NotificationSettings copyWith({
    bool? telegramEnabled,
    String? telegramBotToken,
    bool? sendOnEnter,
    bool? sendOnExit,
    bool? includeCoordinates,
    bool? includeMapLink,
    String? deviceName,
  }) =>
      NotificationSettings(
        telegramEnabled: telegramEnabled ?? this.telegramEnabled,
        telegramBotToken: telegramBotToken ?? this.telegramBotToken,
        sendOnEnter: sendOnEnter ?? this.sendOnEnter,
        sendOnExit: sendOnExit ?? this.sendOnExit,
        includeCoordinates: includeCoordinates ?? this.includeCoordinates,
        includeMapLink: includeMapLink ?? this.includeMapLink,
        deviceName: deviceName ?? this.deviceName,
      );
}
