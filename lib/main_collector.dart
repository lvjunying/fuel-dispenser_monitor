import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'providers/collector_provider.dart';

/// 采集端 APP 入口
///
/// 运行在手机 A 上，负责：
/// - 采集摄像头画面
/// - AI 识别游标卡尺读数
/// - 运行信令服务，等待主控端连接
/// - 接收对讲语音并通过蓝牙音箱播放
void main() {
  runApp(const CollectorApp());
}

class CollectorApp extends StatelessWidget {
  const CollectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CollectorProvider()),
      ],
      child: MaterialApp(
        title: '采集端 - 加油机自动检定监控',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.teal,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0A0E17),
          cardColor: const Color(0xFF111827),
          dividerColor: const Color(0xFF243044),
          textTheme: const TextTheme(
            bodyMedium: TextStyle(color: Color(0xFFE8EDF5)),
          ),
        ),
        home: const CollectorHomePage(),
      ),
    );
  }
}
