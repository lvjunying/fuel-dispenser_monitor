import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/collector_provider.dart';
import 'settings_page.dart';

/// 采集端主页
class CollectorHomePage extends StatefulWidget {
  const CollectorHomePage({super.key});

  @override
  State<CollectorHomePage> createState() => _CollectorHomePageState();
}

class _CollectorHomePageState extends State<CollectorHomePage> {
  @override
  void initState() {
    super.initState();
    // 自动开启摄像头
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CollectorProvider>().startCamera();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('采集端'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CollectorSettingsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<CollectorProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              // 视频预览区域
              Expanded(
                flex: 3,
                child: Container(
                  color: Colors.black,
                  child: provider.isCameraOn
                      ? _buildVideoView(provider)
                      : const Center(
                          child: Text(
                            '摄像头未开启',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                ),
              ),

              // 状态信息区
              Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF111827),
                child: Column(
                  children: [
                    // 卡尺读数（红色大字）
                    _buildCaliperReading(provider),
                    const SizedBox(height: 16),
                    // 状态行
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatusItem(
                          icon: Icons.camera_alt,
                          label: '摄像头',
                          active: provider.isCameraOn,
                        ),
                        _buildStatusItem(
                          icon: Icons.auto_awesome,
                          label: '卡尺识别',
                          active: provider.isCaliperRecognitionEnabled,
                        ),
                        _buildStatusItem(
                          icon: Icons.wifi,
                          label: '主控连接',
                          active: provider.hasMasterConnection,
                        ),
                        _buildStatusItem(
                          icon: Icons.mic,
                          label: '对讲',
                          active: provider.isIntercomActive,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 底部控制按钮
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      icon: provider.isFlashlightOn
                          ? Icons.flash_on
                          : Icons.flash_off,
                      label: '闪光灯',
                      onTap: provider.toggleFlashlight,
                      active: provider.isFlashlightOn,
                    ),
                    _buildControlButton(
                      icon: Icons.flip_camera_android,
                      label: '切换镜头',
                      onTap: provider.switchCamera,
                    ),
                    _buildControlButton(
                      icon: provider.isCaliperRecognitionEnabled
                          ? Icons.analytics
                          : Icons.analytics_outlined,
                      label: provider.isCaliperRecognitionEnabled
                          ? '识别中'
                          : '识别关',
                      onTap: () => provider.toggleCaliperRecognition(
                        !provider.isCaliperRecognitionEnabled,
                      ),
                      active: provider.isCaliperRecognitionEnabled,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVideoView(CollectorProvider provider) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RTCVideoView(provider.localRenderer),
        // 右上角：卡尺读数（红色大字）
        Positioned(
          top: 16,
          right: 16,
          child: _buildReadingOverlay(provider),
        ),
        // 左上角：设备名称
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              provider.deviceName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReadingOverlay(CollectorProvider provider) {
    final reading = provider.latestReading;
    if (reading == null || !provider.isCaliperRecognitionEnabled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          '读数: -- mm',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.redAccent, width: 1),
      ),
      child: Text(
        '读数: ${reading.displayText}',
        style: const TextStyle(
          color: Colors.redAccent,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  Widget _buildCaliperReading(CollectorProvider provider) {
    final reading = provider.latestReading;
    return Column(
      children: [
        const Text(
          '游标卡尺读数',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          reading?.displayText ?? '-- mm',
          style: TextStyle(
            color: reading != null ? Colors.redAccent : Colors.grey,
            fontSize: 36,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        if (reading != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '置信度: ${(reading.confidence * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusItem({
    required IconData icon,
    required String label,
    required bool active,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: active ? Colors.tealAccent : Colors.grey,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: active ? Colors.white70 : Colors.grey,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: active ? Colors.teal : const Color(0xFF1A2332),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: active ? Colors.tealAccent : const Color(0xFF243044),
              ),
            ),
            child: Icon(
              icon,
              color: active ? Colors.white : Colors.white70,
              size: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
