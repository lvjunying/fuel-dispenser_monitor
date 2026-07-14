import 'package:flutter/material.dart';

import 'master/pages/home_page.dart' as master;
import 'collector/pages/home_page.dart' as collector;
import 'master/providers/master_provider.dart';
import 'collector/providers/collector_provider.dart';
import 'package:provider/provider.dart';

/// 统一入口 - 启动时选择模式
///
/// 实际部署时建议拆成两个 APP：
/// - main_master.dart  → 主控端
/// - main_collector.dart → 采集端
///
/// 这个 main.dart 仅用于开发调试，方便在一个项目中切换两种模式。
void main() {
  runApp(const ModeSelectorApp());
}

class ModeSelectorApp extends StatelessWidget {
  const ModeSelectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '加油机自动检定监控',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E17),
      ),
      home: const ModeSelectorPage(),
    );
  }
}

class ModeSelectorPage extends StatelessWidget {
  const ModeSelectorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('加油机自动检定监控软件'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.local_gas_station,
                size: 72,
                color: Colors.tealAccent,
              ),
              const SizedBox(height: 24),
              const Text(
                '请选择运行模式',
                style: TextStyle(fontSize: 18, color: Colors.white70),
              ),
              const SizedBox(height: 32),
              // 主控端
              _buildModeCard(
                context,
                icon: Icons.phone_android,
                title: '主控端模式',
                subtitle: '查看多路监控、卡尺读数、对讲喊话\n（手机B - 提供热点）',
                color: Colors.blueAccent,
                onTap: () => _launchMaster(context),
              ),
              const SizedBox(height: 16),
              // 采集端
              _buildModeCard(
                context,
                icon: Icons.camera_alt,
                title: '采集端模式',
                subtitle: '采集视频、识别卡尺读数、播放语音\n（手机A - 对准卡尺）',
                color: Colors.teal,
                onTap: () => _launchCollector(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 18),
          ],
        ),
      ),
    );
  }

  void _launchMaster(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => MasterProvider(),
          child: const master.MasterHomePage(),
        ),
      ),
    );
  }

  void _launchCollector(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => CollectorProvider(),
          child: const collector.CollectorHomePage(),
        ),
      ),
    );
  }
}
