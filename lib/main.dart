import 'dart:async';

import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'admin_login_page.dart';
import 'battery_display.dart';
import 'firebase_web_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // firebase_core has no native implementation on Linux desktop at all, so it
  // is skipped there — auth_repo/message_repo fall back to plain REST calls
  // instead of the native SDK on that platform.
  final isLinuxDesktop = !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;
  if (!isLinuxDesktop) {
    await Firebase.initializeApp(options: kIsWeb ? webFirebaseOptions : null);
  }
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const WidgetBateraiApp(),
    ),
  );
}

class WidgetBateraiApp extends StatelessWidget {
  const WidgetBateraiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      title: 'Widget Baterai',
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _batteryOptimChannel = MethodChannel(
    'xinac.com/battery_optim',
  );

  String? _status;
  int _titleTapCount = 0;
  Timer? _tapResetTimer;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _pinWidget() async {
    if (!_isAndroid) {
      setState(() => _status = 'Fitur "Tambahkan Widget ke Beranda" cuma tersedia di Android.');
      return;
    }
    final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
    if (!supported) {
      setState(() {
        _status =
            'Launcher tidak mendukung pin otomatis — tambahkan manual lewat tekan lama di beranda, lalu pilih Widgets > Widget Baterai.';
      });
      return;
    }
    await HomeWidget.requestPinWidget(androidName: 'BatteryWidgetProvider');
    setState(() {
      _status = 'Permintaan pin widget dikirim, ikuti konfirmasi di layar beranda.';
    });
  }

  Future<void> _openBatteryOptimizationSettings() async {
    if (!_isAndroid) {
      setState(() => _status = 'Fitur ini cuma tersedia di Android.');
      return;
    }
    await _batteryOptimChannel.invokeMethod('requestIgnoreBatteryOptimizations');
  }

  void _onTitleTap() {
    _titleTapCount++;
    _tapResetTimer?.cancel();
    _tapResetTimer = Timer(const Duration(seconds: 2), () {
      _titleTapCount = 0;
    });
    if (_titleTapCount >= 7) {
      _titleTapCount = 0;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdminLoginPage()),
      );
    }
  }

  @override
  void dispose() {
    _tapResetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: _onTitleTap,
          behavior: HitTestBehavior.opaque,
          child: const Text('Widget Baterai'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const BatteryDisplay(),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Widget Beranda', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const Text(
                      'Tambahkan widget baterai ke layar beranda, lalu matikan optimasi '
                      'baterai untuk aplikasi ini supaya update realtime tidak dihentikan sistem.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: _pinWidget,
                          icon: const Icon(Icons.widgets),
                          label: const Text('Tambahkan Widget ke Beranda'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openBatteryOptimizationSettings,
                          icon: const Icon(Icons.battery_saver),
                          label: const Text('Nonaktifkan Optimasi Baterai'),
                        ),
                      ],
                    ),
                    if (_status != null) ...[
                      const SizedBox(height: 12),
                      Text(_status!, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
