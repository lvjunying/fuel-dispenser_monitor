import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/master_provider.dart';
import '../../common/models/enums.dart';

/// 主控端设置页
class MasterSettingsPage extends StatelessWidget {
  const MasterSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MasterProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        backgroundColor: Colors.blueAccent,
      ),
      body: ListView(
        children: [
          _buildSectionTitle('显示'),
          ListTile(
            leading: const Icon(Icons.grid_view, color: Colors.blueAccent),
            title: const Text('默认布局'),
            subtitle: Text(provider.gridLayout.label),
            onTap: () => _showLayoutDialog(context, provider),
          ),

          _buildSectionTitle('对讲'),
          ListTile(
            leading: const Icon(Icons.mic, color: Colors.blueAccent),
            title: const Text('默认对讲模式'),
            subtitle: Text(provider.intercomMode == IntercomMode.full_duplex
                ? '全双工实时对讲'
                : '按住说话 (PTT)'),
            onTap: () => _showIntercomModeDialog(context, provider),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up, color: Colors.blueAccent),
            title: const Text('默认开启监听'),
            value: provider.isListening,
            onChanged: provider.toggleListening,
          ),

          _buildSectionTitle('关于'),
          const ListTile(
            leading: Icon(Icons.info, color: Colors.grey),
            title: Text('版本'),
            subtitle: Text('v1.0.0'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.blueAccent,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showLayoutDialog(BuildContext context, MasterProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择默认布局'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: GridLayout.values.map((l) {
            return RadioListTile<GridLayout>(
              title: Text(l.label),
              value: l,
              groupValue: provider.gridLayout,
              onChanged: (v) {
                if (v != null) {
                  provider.setGridLayout(v);
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showIntercomModeDialog(BuildContext context, MasterProvider provider) {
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
                  provider.setIntercomMode(v);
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
