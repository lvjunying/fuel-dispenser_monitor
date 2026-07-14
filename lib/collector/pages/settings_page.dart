import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/collector_provider.dart';
import '../../common/models/enums.dart';

/// 采集端设置页
class CollectorSettingsPage extends StatelessWidget {
  const CollectorSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('采集端设置'),
        backgroundColor: Colors.teal,
      ),
      body: Consumer<CollectorProvider>(
        builder: (context, provider, _) {
          return ListView(
            children: [
              _buildSectionTitle('设备信息'),
              ListTile(
                leading: const Icon(Icons.devices, color: Colors.tealAccent),
                title: const Text('设备名称'),
                subtitle: Text(provider.deviceName),
                onTap: () => _showNameDialog(context, provider),
              ),
              ListTile(
                leading: const Icon(Icons.fingerprint, color: Colors.grey),
                title: const Text('设备ID'),
                subtitle: Text(
                  provider.deviceId,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ),

              _buildSectionTitle('视频设置'),
              ListTile(
                leading: const Icon(Icons.high_quality, color: Colors.tealAccent),
                title: const Text('视频画质'),
                subtitle: Text(provider.videoQuality.label),
                onTap: () => _showQualityDialog(context, provider),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.flash_on, color: Colors.tealAccent),
                title: const Text('闪光灯'),
                value: provider.isFlashlightOn,
                onChanged: (_) => provider.toggleFlashlight(),
              ),

              _buildSectionTitle('卡尺识别'),
              SwitchListTile(
                secondary: const Icon(Icons.analytics, color: Colors.redAccent),
                title: const Text('游标卡尺识别'),
                subtitle: const Text('实时识别卡尺读数并上传'),
                value: provider.isCaliperRecognitionEnabled,
                onChanged: provider.toggleCaliperRecognition,
              ),
              ListTile(
                leading: const Icon(Icons.straighten, color: Colors.redAccent),
                title: const Text('卡尺类型 / 精度'),
                subtitle: Text(provider.caliperType.label),
                onTap: () => _showCaliperTypeDialog(context, provider),
              ),

              _buildSectionTitle('音频对讲'),
              ListTile(
                leading: const Icon(Icons.mic, color: Colors.tealAccent),
                title: const Text('对讲模式'),
                subtitle: Text(provider.intercomMode == IntercomMode.full_duplex
                    ? '全双工实时对讲'
                    : '按住说话 (PTT)'),
                onTap: () => _showIntercomModeDialog(context, provider),
              ),

              _buildSectionTitle('网络'),
              ListTile(
                leading: Icon(
                  provider.hasMasterConnection
                      ? Icons.wifi
                      : Icons.wifi_off,
                  color: provider.hasMasterConnection
                      ? Colors.tealAccent
                      : Colors.grey,
                ),
                title: const Text('主控端连接状态'),
                subtitle: Text(
                  provider.hasMasterConnection
                      ? '已连接: ${provider.masterDeviceId}'
                      : '等待主控端连接...',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.tealAccent,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showNameDialog(BuildContext context, CollectorProvider provider) {
    final controller = TextEditingController(text: provider.deviceName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('修改设备名称'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '请输入设备名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              provider.setDeviceName(controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showQualityDialog(BuildContext context, CollectorProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择视频画质'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: VideoQuality.values.map((q) {
            return RadioListTile<VideoQuality>(
              title: Text(q.label),
              value: q,
              groupValue: provider.videoQuality,
              onChanged: (v) {
                if (v != null) {
                  provider.setVideoQuality(v);
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showCaliperTypeDialog(BuildContext context, CollectorProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择卡尺类型'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: CaliperType.values.map((t) {
            return RadioListTile<CaliperType>(
              title: Text(t.label),
              value: t,
              groupValue: provider.caliperType,
              onChanged: (v) {
                if (v != null) {
                  provider.setCaliperType(v);
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showIntercomModeDialog(BuildContext context, CollectorProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择对讲模式'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: IntercomMode.values.map((m) {
            return RadioListTile<IntercomMode>(
              title: Text(m == IntercomMode.full_duplex
                  ? '全双工实时对讲'
                  : '按住说话 (PTT)'),
              subtitle: Text(m == IntercomMode.full_duplex
                  ? '双方可同时说话，像打电话一样'
                  : '按住按钮说话，松开停止，更清晰'),
              value: m,
              groupValue: provider.intercomMode,
              onChanged: (v) {
                if (v != null) {
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}
