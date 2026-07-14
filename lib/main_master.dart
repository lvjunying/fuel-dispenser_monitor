import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'providers/master_provider.dart';

/// 主控端 APP 入口
///
/// 运行在手机 B 上，负责：
/// - 提供 WiFi 热点
/// - 多路视频监控画面显示
/// - 游标卡尺读数实时显示（红色文字）
/// - 全双工语音对讲 / PTT 喊话
/// - 设备管理
void main() {
  runApp(const MasterApp());
}

class MasterApp extends StatelessWidget {
  const MasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MasterProvider()),
      ],
      child: MaterialApp(
        title: '主控端 - 加油机自动检定监控',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0A0E17),
          cardColor: const Color(0xFF111827),
          dividerColor: const Color(0xFF243044),
          textTheme: const TextTheme(
            bodyMedium: TextStyle(color: Color(0xFFE8EDF5)),
          ),
        ),
        home: const MasterHomePage(),
      ),
    );
  }
}
