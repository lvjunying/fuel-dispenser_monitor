import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/master_provider.dart';
import 'devices_page.dart';
import 'settings_page.dart';
import 'phrases_page.dart';
import '../../common/models/enums.dart';

/// 主控端主页
class MasterHomePage extends StatefulWidget {
  const MasterHomePage({super.key});

  @override
  State<MasterHomePage> createState() => _MasterHomePageState();
}

class _MasterHomePageState extends State<MasterHomePage> {
  bool _isPttPressed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<MasterProvider>(
          builder: (context, provider, _) {
            return Column(
              children: [
                // 顶部状态栏
                _buildTopBar(provider),

                // 视频网格区域
                Expanded(
                  child: Container(
                    color: Colors.black,
                    child: const VideoGrid(),
                  ),
                ),

                // 底部控制区
                _buildBottomControls(provider),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(MasterProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF111827),
      child: Row(
        children: [
          // 设备数
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.devices, size: 18, color: Colors.blueAccent),
              const SizedBox(width: 4),
              Text(
                '${provider.deviceCount} 台设备',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const Spacer(),
          // 布局切换
          _buildLayoutButton(
            icon: Icons.crop_16_9,
            label: '单画面',
            active: provider.gridLayout == GridLayout.single,
            onTap: () => provider.setGridLayout(GridLayout.single),
          ),
          const SizedBox(width: 4),
          _buildLayoutButton(
            icon: Icons.grid_view,
            label: '四宫格',
            active: provider.gridLayout == GridLayout.grid_2x2,
            onTap: () => provider.setGridLayout(GridLayout.grid_2x2),
          ),
          const SizedBox(width: 4),
          _buildLayoutButton(
            icon: Icons.grid_3x3,
            label: '九宫格',
            active: provider.gridLayout == GridLayout.grid_3x3,
            onTap: () => provider.setGridLayout(GridLayout.grid_3x3),
          ),
          const Spacer(),
          // 菜单
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'devices':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DevicesPage(),
                    ),
                  );
                  break;
                case 'phrases':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PhrasesPage(),
                    ),
                  );
                  break;
                case 'settings':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MasterSettingsPage(),
                    ),
                  );
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'devices',
                child: Row(
                  children: [
                    Icon(Icons.devices, size: 20),
                    SizedBox(width: 8),
                    Text('设备管理'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'phrases',
                child: Row(
                  children: [
                    Icon(Icons.record_voice_over, size: 20),
                    SizedBox(width: 8),
                    Text('快捷短语'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20),
                    SizedBox(width: 8),
                    Text('设置'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLayoutButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? Colors.blueAccent.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: active ? Colors.blueAccent : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: active ? Colors.blueAccent : Colors.grey),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: active ? Colors.blueAccent : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls(MasterProvider provider) {
    final hasSelected = provider.selectedDeviceId != null;
    final selectedId = provider.selectedDeviceId ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      color: const Color(0xFF111827),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 对讲模式切换
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildModeButton(
                label: 'PTT 按住说话',
                active: provider.intercomMode == IntercomMode.ptt,
                onTap: () => provider.setIntercomMode(IntercomMode.ptt),
              ),
              const SizedBox(width: 12),
              _buildModeButton(
                label: '全双工对讲',
                active: provider.intercomMode == IntercomMode.full_duplex,
                onTap: () {
                  provider.setIntercomMode(IntercomMode.full_duplex);
                  if (hasSelected) {
                    if (provider.activeIntercomDeviceId == selectedId) {
                      provider.stopIntercom(selectedId);
                    } else {
                      provider.startIntercom(selectedId);
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 主控制行
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 监听开关
              _buildControlButton(
                icon: provider.isListening ? Icons.volume_up : Icons.volume_off,
                label: '监听',
                active: provider.isListening,
                onTap: hasSelected
                    ? () => provider.toggleListening(!provider.isListening)
                    : null,
              ),
              // PTT 大按钮
              GestureDetector(
                onLongPressStart: hasSelected && provider.intercomMode == IntercomMode.ptt
                    ? (_) {
                        setState(() => _isPttPressed = true);
                        provider.pttPress(selectedId);
                      }
                    : null,
                onLongPressEnd: hasSelected && provider.intercomMode == IntercomMode.ptt
                    ? (_) {
                        setState(() => _isPttPressed = false);
                        provider.pttRelease(selectedId);
                      }
                    : null,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _isPttPressed
                        ? const RadialGradient(
                            colors: [Colors.redAccent, Colors.red],
                          )
                        : RadialGradient(
                            colors: [
                              Colors.redAccent.shade100,
                              Colors.red.shade400
                            ],
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: _isPttPressed
                            ? Colors.redAccent.withOpacity(0.6)
                            : Colors.redAccent.withOpacity(0.3),
                        blurRadius: _isPttPressed ? 20 : 10,
                        spreadRadius: _isPttPressed ? 3 : 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isPttPressed ? Icons.mic : Icons.mic_none,
                        color: Colors.white,
                        size: 36,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isPttPressed ? '说话中' : '按住喊话',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // 设备管理
              _buildControlButton(
                icon: Icons.devices,
                label: '设备',
                active: false,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DevicesPage(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.blueAccent : const Color(0xFF1A2332),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? Colors.blueAccent : const Color(0xFF243044),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required bool active,
    VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: active ? Colors.blueAccent : const Color(0xFF1A2332),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: active
                    ? Colors.blueAccent
                    : const Color(0xFF243044),
              ),
            ),
            child: Icon(
              icon,
              color: enabled
                  ? (active ? Colors.white : Colors.white70)
                  : Colors.white30,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: enabled ? Colors.white70 : Colors.white30,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// 避免循环 import
import '../widgets/video_grid.dart';
