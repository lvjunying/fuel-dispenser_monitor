import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/master_provider.dart';
import 'video_tile.dart';
import '../../common/models/enums.dart';

/// 多画面视频网格组件
class VideoGrid extends StatelessWidget {
  const VideoGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MasterProvider>();
    final devices = provider.devices;
    final layout = provider.gridLayout;

    if (devices.isEmpty) {
      return _buildEmptyState();
    }

    switch (layout) {
      case GridLayout.single:
        return _buildSingleLayout(provider, devices);
      case GridLayout.grid_2x2:
        return _buildGridLayout(provider, devices, 2);
      case GridLayout.grid_3x3:
        return _buildGridLayout(provider, devices, 3);
    }
  }

  Widget _buildEmptyState() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              color: Colors.white30,
              size: 64,
            ),
            const SizedBox(height: 16),
            const Text(
              '暂无设备',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              '请在设置中添加采集设备',
              style: TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleLayout(MasterProvider provider, List devices) {
    final deviceId = provider.selectedDeviceId ?? devices.first.deviceId;
    final device = devices.firstWhere(
      (d) => d.deviceId == deviceId,
      orElse: () => devices.first,
    );

    return VideoTile(
      key: ValueKey(device.deviceId),
      deviceId: device.deviceId,
      deviceName: device.name,
      isSelected: true,
      onTap: () {},
    );
  }

  Widget _buildGridLayout(
    MasterProvider provider,
    List devices,
    int crossAxisCount,
  ) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 4 / 3,
      ),
      itemCount: devices.length,
      itemBuilder: (context, index) {
        final device = devices[index];
        return VideoTile(
          key: ValueKey(device.deviceId),
          deviceId: device.deviceId,
          deviceName: device.name,
          isSelected: provider.selectedDeviceId == device.deviceId,
          onTap: () => provider.selectDevice(device.deviceId),
        );
      },
    );
  }
}
