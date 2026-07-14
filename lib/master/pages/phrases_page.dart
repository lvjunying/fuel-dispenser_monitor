import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/master_provider.dart';

/// 快捷短语页面
class PhrasesPage extends StatefulWidget {
  const PhrasesPage({super.key});

  @override
  State<PhrasesPage> createState() => _PhrasesPageState();
}

class _PhrasesPageState extends State<PhrasesPage> {
  // 预设常用短语
  final List<String> _phrases = [
    '开始加油',
    '停止加油',
    '请稍等',
    '读数记录',
    '请确认',
    '液位稳定',
    '准备下一次',
    '检定完成',
    '请注意',
    '请离开',
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MasterProvider>();
    final hasSelected = provider.selectedDeviceId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('快捷短语'),
        backgroundColor: Colors.blueAccent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(8),
        itemCount: _phrases.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final phrase = _phrases[index];
          return Card(
            color: const Color(0xFF111827),
            child: ListTile(
              leading: const Icon(Icons.record_voice_over,
                  color: Colors.blueAccent),
              title: Text(phrase),
              trailing: hasSelected
                  ? ElevatedButton.icon(
                      onPressed: () {
                        provider.sendTtsPhrase(
                          provider.selectedDeviceId!,
                          phrase,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('已播放: $phrase')),
                        );
                      },
                      icon: const Icon(Icons.volume_up, size: 18),
                      label: const Text('播放'),
                    )
                  : const Text('请先选择设备',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          );
        },
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加快捷短语'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '请输入短语内容'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                setState(() {
                  _phrases.add(controller.text.trim());
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }
}
