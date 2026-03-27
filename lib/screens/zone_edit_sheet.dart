import 'package:flutter/material.dart';
import '../models/geofence_zone.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ZoneEditSheet extends StatefulWidget {
  final GeofenceZone zone;
  final bool isNew;

  const ZoneEditSheet({super.key, required this.zone, required this.isNew});

  @override
  State<ZoneEditSheet> createState() => _ZoneEditSheetState();
}

class _ZoneEditSheetState extends State<ZoneEditSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _chatIdCtrl;
  late TextEditingController _customMsgCtrl;
  late double _radius;
  late bool _isActive;
  late bool _notifyOnEnter;
  late bool _notifyOnExit;
  late String _selectedColor;

  final List<String> _colorOptions = [
    '#18181B', // black
    '#EF4444', // red
    '#F59E0B', // amber
    '#22C55E', // green
    '#3B82F6', // blue
    '#8B5CF6', // violet
    '#EC4899', // pink
    '#06B6D4', // cyan
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.zone.name);
    _chatIdCtrl = TextEditingController(text: widget.zone.customChatId);
    _customMsgCtrl = TextEditingController(text: widget.zone.customMessage);
    _radius = widget.zone.radius.clamp(50.0, 5000.0);
    _isActive = widget.zone.isActive;
    _notifyOnEnter = widget.zone.notifyOnEnter;
    _notifyOnExit = widget.zone.notifyOnExit;
    _selectedColor = widget.zone.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _chatIdCtrl.dispose();
    _customMsgCtrl.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.pop(
      context,
      widget.zone.copyWith(
        name: _nameCtrl.text.trim().isEmpty ? 'พื้นที่' : _nameCtrl.text.trim(),
        radius: _radius,
        isActive: _isActive,
        notifyOnEnter: _notifyOnEnter,
        notifyOnExit: _notifyOnExit,
        color: _selectedColor,
        customChatId: _chatIdCtrl.text.trim(),
        customMessage: _customMsgCtrl.text.trim(),
      ),
    );
  }

  void _delete() {
    Navigator.pop(context, widget.zone.copyWith(id: '__deleted__'));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.only(bottom: bottom + 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.isNew ? 'เพิ่มพื้นที่ใหม่' : 'แก้ไขพื้นที่',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (!widget.isNew)
                        GestureDetector(
                          onTap: _showDeleteConfirm,
                          child: const AppBadge(
                            label: 'ลบพื้นที่',
                            color: Color(0xFFFEE2E2),
                            textColor: AppTheme.destructive,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.zone.latitude.toStringAsFixed(5)}, ${widget.zone.longitude.toStringAsFixed(5)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),

                  // Name
                  const _Label('ชื่อพื้นที่'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'เช่น บ้าน, โรงเรียน, ออฟฟิศ',
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 20),

                  // Radius (circle only) / Polygon info
                  if (!widget.zone.isPolygon) ...[
                    _Label('รัศมี  ${_radius.toInt()} เมตร'),
                    Slider(
                      value: _radius,
                      min: 50,
                      max: 5000,
                      divisions: 99,
                      activeColor: AppTheme.foreground,
                      inactiveColor: AppTheme.muted,
                      onChanged: (v) => setState(() => _radius = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('50 ม.',
                            style: Theme.of(context).textTheme.labelSmall),
                        Text('5 กม.',
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ] else ...[
                    const _Label('Polygon'),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.polyline,
                              size: 16, color: Color(0xFF6D28D9)),
                          const SizedBox(width: 8),
                          Text(
                            '${widget.zone.polygonPoints.length} จุด',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6D28D9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Color
                  const _Label('สี'),
                  const SizedBox(height: 8),
                  Row(
                    children: _colorOptions.map((c) {
                      final color = Color(int.parse(c.replaceAll('#', '0xFF')));
                      final selected = _selectedColor == c;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedColor = c),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    width: 2)
                                : null,
                          ),
                          child: selected
                              ? const Icon(Icons.check,
                                  color: Colors.white, size: 14)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Chat ID เฉพาะพื้นที่นี้
                  const _Label('Telegram Chat ID (เฉพาะพื้นที่นี้)'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _chatIdCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true),
                    decoration: const InputDecoration(
                      hintText: 'เช่น -100123456789 หรือ @channel_name',
                      prefixIcon: Icon(Icons.tag, size: 18),
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 20),

                  // ข้อความพิเศษสำหรับพื้นที่นี้
                  const _Label('ข้อความพิเศษ (เพิ่มเติม)'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _customMsgCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'ข้อความที่ต้องการแนบเพิ่มเติม (ถ้าไม่กรอกจะไม่แสดง)',
                      alignLabelWithHint: true,
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 20),

                  // Toggles
                  _ToggleRow(
                    label: 'เปิดใช้งาน',
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                  const SizedBox(height: 10),
                  _ToggleRow(
                    label: 'แจ้งเตือนเมื่อเข้าพื้นที่',
                    value: _notifyOnEnter,
                    onChanged: (v) => setState(() => _notifyOnEnter = v),
                  ),
                  const SizedBox(height: 10),
                  _ToggleRow(
                    label: 'แจ้งเตือนเมื่อออกจากพื้นที่',
                    value: _notifyOnExit,
                    onChanged: (v) => setState(() => _notifyOnExit = v),
                  ),
                  const SizedBox(height: 24),

                  // Actions
                  Row(
                    children: [
                      if (!widget.isNew)
                        Expanded(
                          child: AppButton(
                            label: 'ยกเลิก',
                            variant: ButtonVariant.outlined,
                            onPressed: () =>
                                Navigator.pop(context, widget.zone),
                            fullWidth: true,
                          ),
                        ),
                      if (!widget.isNew) const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          label: widget.isNew ? 'บันทึกพื้นที่' : 'บันทึก',
                          variant: ButtonVariant.filled,
                          onPressed: _save,
                          fullWidth: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirm() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('ลบพื้นที่?'),
        content: Text('ต้องการลบ "${_nameCtrl.text}" ออกจากระบบหรือไม่'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _delete();
            },
            child:
                const Text('ลบ', style: TextStyle(color: AppTheme.destructive)),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppTheme.mutedForeground,
        ),
      );
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      );
}
