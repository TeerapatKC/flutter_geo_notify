import 'package:flutter/material.dart';
import '../models/notification_settings.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late NotificationSettings _s;
  bool _loading = true;
  String? _botName;

  final _botTokenCtrl = TextEditingController();
  final _deviceNameCtrl = TextEditingController();
  bool _obscureToken = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _botTokenCtrl.dispose();
    _deviceNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await StorageService.instance.loadSettings();
    _botTokenCtrl.text = s.telegramBotToken;
    _deviceNameCtrl.text = s.deviceName;
    setState(() {
      _s = s;
      _loading = false;
    });
    if (s.telegramBotToken.isNotEmpty) _fetchBotName(s.telegramBotToken);
  }

  Future<void> _fetchBotName(String token) async {
    final name = await NotificationService.instance.getBotName(token);
    if (mounted) setState(() => _botName = name != null ? '@$name' : null);
  }

  Future<void> _save() async {
    final updated = _s.copyWith(
      telegramBotToken: _botTokenCtrl.text.trim(),
      deviceName: _deviceNameCtrl.text.trim().isEmpty
          ? 'My Device'
          : _deviceNameCtrl.text.trim(),
    );
    await StorageService.instance.saveSettings(updated);
    setState(() => _s = updated);
    _fetchBotName(updated.telegramBotToken);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('บันทึกการตั้งค่าแล้ว'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('ตั้งค่า'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppButton(
              label: 'บันทึก',
              onPressed: _save,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Device name
              const _Section('อุปกรณ์'),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('ชื่ออุปกรณ์'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _deviceNameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'เช่น โทรศัพท์ส่วนตัว, แท็บเล็ต',
                        prefixIcon: Icon(Icons.smartphone_outlined, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Telegram Bot
              const _Section('Telegram Bot'),
              const SizedBox(height: 8),
              const _InfoCard(
                children: [
                  _Step('1', 'เปิด Telegram แล้วค้นหา @BotFather'),
                  _Step('2', 'พิมพ์ /newbot แล้วตั้งชื่อ Bot'),
                  _Step('3', 'คัดลอก Token ที่ได้รับมาใส่ด้านล่าง'),
                  _Step('4', 'กำหนด Chat ID ของแต่ละพื้นที่ในหน้า "พื้นที่"'),
                ],
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Enable toggle
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF0088CC),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Telegram Bot',
                            style: TextStyle(
                                fontWeight: FontWeight.w500, fontSize: 15),
                          ),
                        ),
                        if (_botName != null)
                          AppBadge(
                            label: _botName!,
                            color: const Color(0xFFE7F4FB),
                            textColor: const Color(0xFF0088CC),
                          ),
                        const SizedBox(width: 8),
                        Switch(
                          value: _s.telegramEnabled,
                          onChanged: (v) => setState(
                              () => _s = _s.copyWith(telegramEnabled: v)),
                        ),
                      ],
                    ),

                    if (_s.telegramEnabled) ...[
                      const AppSeparator(
                          padding: EdgeInsets.symmetric(vertical: 14)),

                      // Bot Token
                      const _FieldLabel('Bot Token'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _botTokenCtrl,
                        obscureText: _obscureToken,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 13),
                        decoration: InputDecoration(
                          hintText: '123456789:ABCdef...',
                          prefixIcon:
                              const Icon(Icons.smart_toy_outlined, size: 18),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                            onPressed: () =>
                                setState(() => _obscureToken = !_obscureToken),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Alert options
              const _Section('ตัวเลือกการแจ้งเตือน'),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  children: [
                    _Toggle(
                      label: 'แจ้งเตือนเมื่อเข้าพื้นที่',
                      subtitle: 'ส่ง Telegram เมื่ออุปกรณ์เข้าสู่ Geofence',
                      value: _s.sendOnEnter,
                      onChanged: (v) =>
                          setState(() => _s = _s.copyWith(sendOnEnter: v)),
                    ),
                    const AppSeparator(
                        padding: EdgeInsets.symmetric(vertical: 2)),
                    _Toggle(
                      label: 'แจ้งเตือนเมื่อออกจากพื้นที่',
                      subtitle: 'ส่ง Telegram เมื่ออุปกรณ์ออกจาก Geofence',
                      value: _s.sendOnExit,
                      onChanged: (v) =>
                          setState(() => _s = _s.copyWith(sendOnExit: v)),
                    ),
                    const AppSeparator(
                        padding: EdgeInsets.symmetric(vertical: 2)),
                    _Toggle(
                      label: 'แนบพิกัด GPS',
                      subtitle: 'รวม lat/lng ในข้อความแจ้งเตือน',
                      value: _s.includeCoordinates,
                      onChanged: (v) => setState(
                          () => _s = _s.copyWith(includeCoordinates: v)),
                    ),
                    const AppSeparator(
                        padding: EdgeInsets.symmetric(vertical: 2)),
                    _Toggle(
                      label: 'แนบลิงก์ OpenStreetMap',
                      subtitle: 'เปิดแผนที่ดูตำแหน่งได้ทันที',
                      value: _s.includeMapLink,
                      onChanged: (v) =>
                          setState(() => _s = _s.copyWith(includeMapLink: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.mutedForeground,
          letterSpacing: 0.8,
        ),
      );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppTheme.mutedForeground,
        ),
      );
}

class _Toggle extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodyMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      );
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.muted,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
}

class _Step extends StatelessWidget {
  final String num;
  final String text;
  const _Step(this.num, this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$num.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedForeground,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.mutedForeground),
              ),
            ),
          ],
        ),
      );
}
