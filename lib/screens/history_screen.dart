import 'package:flutter/material.dart';
import '../models/alert_history.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<AlertHistory> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await StorageService.instance.loadHistory();
    setState(() {
      _history = h;
      _loading = false;
    });
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('ลบประวัติทั้งหมด?'),
        content: const Text('การดำเนินการนี้ไม่สามารถยกเลิกได้'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('ลบ', style: TextStyle(color: AppTheme.destructive)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await StorageService.instance.clearHistory();
      setState(() => _history = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ประวัติ'),
        actions: [
          if (_history.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: _clearHistory,
                child: const AppBadge(
                  label: 'ล้างประวัติ',
                  color: Color(0xFFFEE2E2),
                  textColor: AppTheme.destructive,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? const EmptyState(
                  title: 'ยังไม่มีประวัติ',
                  subtitle:
                      'ประวัติการเข้า-ออกพื้นที่จะปรากฏที่นี่\nเมื่อเปิดการติดตามและเข้า-ออกพื้นที่',
                  icon: Icon(Icons.history,
                      size: 48, color: AppTheme.mutedForeground),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    itemCount: _history.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _HistoryCard(entry: _history[i]),
                  ),
                ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final AlertHistory entry;
  const _HistoryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isEnter = entry.type == AlertType.enter;
    final color = isEnter ? AppTheme.success : AppTheme.warning;
    final icon = isEnter ? Icons.login_rounded : Icons.logout_rounded;
    final label = isEnter ? 'เข้า' : 'ออก';

    final dt = entry.timestamp;
    final dateStr =
        '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    final timeStr =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.zoneName,
                        style: Theme.of(context).textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AppBadge(
                      label: label,
                      color: color.withValues(alpha: 0.12),
                      textColor: color,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$dateStr   $timeStr',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.latitude.toStringAsFixed(5)}, ${entry.longitude.toStringAsFixed(5)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          // Telegram status
          const SizedBox(width: 8),
          _TgStatus(sent: entry.notificationSent),
        ],
      ),
    );
  }
}

class _TgStatus extends StatelessWidget {
  final bool sent;
  const _TgStatus({required this.sent});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          sent ? Icons.check_circle_outline : Icons.error_outline,
          size: 16,
          color: sent ? AppTheme.success : AppTheme.mutedForeground,
        ),
        const SizedBox(height: 2),
        Text(
          'TG',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: sent ? AppTheme.success : AppTheme.mutedForeground,
          ),
        ),
      ],
    );
  }
}
