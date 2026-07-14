import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/master_provider.dart';
import '../../common/models/models.dart';

/// 设备管理页面
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final _ipController = TextEditingController(text: '192.168.43.');
  final _portController = TextEditingController(text: '8080');

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设备管理'),
        backgroundColor: Colors.blueAccent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
      body: Consumer<MasterProvider>(
        builder: (context, provider, _) {
          if (provider.devices.isEmpty) {
            return Center(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.devices_other,
                  size: 64,
                  color: Colors.white30,
                ),
                const SizedBox(height: 16),
                const Text(
                  '暂无设备',
                  style: TextStyle(color: Colors.white54, fontSize: 16),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () => _showAddDialog(context),
                  icon: const Icon(Icons.add),
                  label: const Text('添加设备'),
                ),
              ],
            ),
          );
        }

          return ListView.separated(
            itemCount: provider.devices.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final device = provider.devices[index];
              return _buildDeviceItem(context, provider, device);
            },
          );
        },
      ),
    );
  }

  Widget _buildDeviceItem(
    BuildContext context,
    MasterProvider provider,
    DeviceInfo device,
  ) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: device.isOnline
            ? Colors.blueAccent.withOpacity(0.2)
            : Colors.grey.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.smartphone,
          color: device.isOnline ? Colors.blueAccent : Colors.grey,
        ),
      ),
      title: Text(device.name),
      subtitle: Text(
        '${device.deviceId}\n${device.isOnline ? "在线" : "离线"}',
        style: TextStyle(
          color: device.isOnline ? Colors.green : Colors.grey,
          fontSize: 12,
        ),
      ),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          switch (value) {
            case 'rename':
              _showRenameDialog(context, provider, device);
              break;
            case 'delete':
              provider.removeDevice(device.deviceId);
              break;
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'rename',
            child: Text('重命名'),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Text('删除'),
          ),
        ],
      ),
      onTap: () {
        provider.selectDevice(device.deviceId);
        Navigator.pop(context);
      },
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加采集设备'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _ipController,
              decoration: const InputDecoration(
                labelText: '设备 IP 地址',
                hintText: '192.168.43.x',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portController,
              decoration: const InputDecoration(
                labelText: '端口号',
                hintText: '8080',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ip = _ipController.text.trim();
              final port = int.tryParse(_portController.text.trim()) ?? 8080;
              if (ip.isNotEmpty) {
                final provider = context.read<MasterProvider>();
                final success = await provider.connectToDevice(ip, port);
                if (success && context.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('正在连接设备...')),
                  );
                }
              }
            },
            child: const Text('连接'),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(
    BuildContext context,
    MasterProvider provider,
    DeviceInfo device,
  ) {
    final controller = TextEditingController(text: device.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名设备'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '请输入设备名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
            // 重命名逻辑
            Navigator.pop(ctx);
          },
          child: const Text('确定'),
        ],
      ),
    );
  }
}
