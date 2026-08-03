import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';

class BatteryDisplay extends StatefulWidget {
  const BatteryDisplay({super.key});

  @override
  State<BatteryDisplay> createState() => _BatteryDisplayState();
}

class _BatteryDisplayState extends State<BatteryDisplay> {
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _stateSub;
  Timer? _poll;
  int _level = -1;
  BatteryState _state = BatteryState.unknown;
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _stateSub = _battery.onBatteryStateChanged.listen(
      (state) {
        if (!mounted) return;
        setState(() => _state = state);
        _refreshLevel();
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _unavailable = true);
      },
    );
    _poll = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (!mounted) return;
      setState(() {
        _level = level;
        _state = state;
        _unavailable = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _unavailable = true);
    }
  }

  Future<void> _refreshLevel() async {
    try {
      final level = await _battery.batteryLevel;
      if (!mounted) return;
      setState(() => _level = level);
    } catch (_) {
      if (!mounted) return;
      setState(() => _unavailable = true);
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  bool get _charging => _state == BatteryState.charging || _state == BatteryState.full;

  Color get _color {
    if (_unavailable) return Colors.grey;
    if (_charging) return Colors.blue;
    if (_level < 0) return Colors.grey;
    if (_level < 20) return Colors.red;
    if (_level < 60) return Colors.amber;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: (_unavailable || _level < 0) ? null : _level / 100,
                    strokeWidth: 6,
                    color: _color,
                    backgroundColor: _color.withValues(alpha: 0.2),
                  ),
                  Text(
                    (_unavailable || _level < 0) ? '--' : '$_level%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _unavailable
                        ? 'Status baterai tidak tersedia'
                        : (_charging ? 'Sedang mengisi daya' : 'Menggunakan baterai'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _unavailable
                        ? 'Perangkat/sistem ini tidak menyediakan data baterai (mis. UPower belum aktif di Linux).'
                        : 'Status ini juga tersinkron ke widget di beranda secara realtime.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (_charging && !_unavailable) const Icon(Icons.bolt, color: Colors.blue),
          ],
        ),
      ),
    );
  }
}
