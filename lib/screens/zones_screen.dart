import 'package:flutter/material.dart';
import '../models/geofence_zone.dart';
import '../services/geofence_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'zone_edit_sheet.dart';

class ZonesScreen extends StatefulWidget {
  const ZonesScreen({super.key});

  @override
  State<ZonesScreen> createState() => _ZonesScreenState();
}

class _ZonesScreenState extends State<ZonesScreen> {
  List<GeofenceZone> _zones = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final zones = await StorageService.instance.loadZones();
    setState(() {
      _zones = zones;
      _loading = false;
    });
  }

  Future<void> _toggleZone(GeofenceZone zone) async {
    final idx = _zones.indexWhere((z) => z.id == zone.id);
    if (idx < 0) return;
    _zones[idx] = zone.copyWith(isActive: !zone.isActive);
    await StorageService.instance.saveZones(_zones);
    setState(() {});
  }

  Future<void> _editZone(GeofenceZone zone) async {
    final updated = await showModalBottomSheet<GeofenceZone>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ZoneEditSheet(zone: zone, isNew: false),
    );

    if (updated == null) {
      // dismissed by tapping outside — no change
      return;
    } else if (updated.id == '__deleted__') {
      _zones.removeWhere((z) => z.id == zone.id);
    } else {
      final idx = _zones.indexWhere((z) => z.id == zone.id);
      if (idx >= 0) _zones[idx] = updated;
      GeofenceService.instance.reEvaluateZone(updated);
    }
    await StorageService.instance.saveZones(_zones);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('พื้นที่'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppBadge(
              label: '${_zones.length} พื้นที่',
              color: AppTheme.muted,
              textColor: AppTheme.mutedForeground,
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _zones.isEmpty
              ? const EmptyState(
                  title: 'ยังไม่มีพื้นที่',
                  subtitle: 'ไปที่แผนที่แล้วแตะเพื่อเพิ่มพื้นที่ Geofence',
                  icon: Icon(
                    Icons.map_outlined,
                    size: 48,
                    color: AppTheme.mutedForeground,
                  ),
                )
              : ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: _zones.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _ZoneCard(
                    zone: _zones[i],
                    onEdit: () => _editZone(_zones[i]),
                    onToggle: () => _toggleZone(_zones[i]),
                  ),
                ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  final GeofenceZone zone;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  const _ZoneCard({
    required this.zone,
    required this.onEdit,
    required this.onToggle,
  });

  Color get _color {
    try {
      return Color(int.parse(zone.color.replaceAll('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onEdit,
      child: Row(
        children: [
          // Color dot
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: _color.withValues(alpha: 0.3), width: 1),
            ),
            child: Icon(Icons.location_on_outlined, color: _color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      zone.name,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(width: 8),
                    if (zone.isPolygon)
                      const AppBadge(
                        label: 'Polygon',
                        color: Color(0xFFEDE9FE),
                        textColor: Color(0xFF6D28D9),
                      ),
                    if (!zone.isActive) ...[
                      const SizedBox(width: 4),
                      const AppBadge(
                        label: 'ปิดอยู่',
                        color: AppTheme.muted,
                        textColor: AppTheme.mutedForeground,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  zone.isPolygon
                      ? '${zone.polygonPoints.length} จุด  •  ${zone.latitude.toStringAsFixed(4)}, ${zone.longitude.toStringAsFixed(4)}'
                      : 'รัศมี ${zone.radius.toInt()} ม.  •  ${zone.latitude.toStringAsFixed(4)}, ${zone.longitude.toStringAsFixed(4)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (zone.notifyOnEnter)
                      const _ChipLabel('เข้า', Colors.green),
                    if (zone.notifyOnExit) ...[
                      const SizedBox(width: 4),
                      const _ChipLabel('ออก', Colors.orange),
                    ],
                    if (zone.customChatId.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      const _ChipLabel('Chat ID ✓', Color(0xFF0088CC)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: zone.isActive,
            onChanged: (_) => onToggle(),
          ),
        ],
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _ChipLabel(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}
