import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/enums.dart';
import '../models/models.dart';

/// 信令服务 - 主控端使用（连接到采集端）
class SignalingClient {
  final Logger _logger = Logger();
  WebSocketChannel? _channel;

  final String localDeviceId;
  final ValueNotifier<bool> isConnected = ValueNotifier(false);

  // 消息回调
  void Function(SignalingMessage message)? onMessage;
  void Function()? onConnected;
  void Function(dynamic error)? onError;
  void Function()? onDisconnected;

  SignalingClient({required this.localDeviceId});

  /// 连接到采集端
  Future<bool> connect(String ip, int port) async {
    try {
      final uri = Uri.parse('ws://$ip:$port');
      _logger.i('Connecting to signaling server: $uri');

      _channel = WebSocketChannel.connect(uri);

      // 监听消息
      _channel!.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String) as Map<String, dynamic>;
            final msg = SignalingMessage.fromJson(json);
            _logger.d('Received message: ${msg.type.name}');
            onMessage?.call(msg);
          } catch (e) {
            _logger.w('Failed to parse message: $e');
          }
        },
        onDone: () {
          _logger.w('Signaling connection closed');
          isConnected.value = false;
          onDisconnected?.call();
        },
        onError: (error) {
          _logger.e('Signaling error: $error');
          isConnected.value = false;
          onError?.call(error);
        },
        cancelOnError: false,
      );

      // 等待连接建立（简单延迟）
      await Future.delayed(const Duration(milliseconds: 500));
      isConnected.value = true;
      onConnected?.call();

      // 发送 hello 消息
      send(SignalingMessage(
        type: SignalingType.device_hello,
        fromDeviceId: localDeviceId,
        data: {
          'type': DeviceType.master.name,
          'name': '主控端',
        },
      ));

      return true;
    } catch (e) {
      _logger.e('Failed to connect: $e');
      onError?.call(e);
      return false;
    }
  }

  /// 发送消息
  void send(SignalingMessage message) {
    if (_channel == null || !isConnected.value) {
      _logger.w('Cannot send: not connected');
      return;
    }
    final json = jsonEncode(message.toJson());
    _channel!.sink.add(json);
    _logger.d('Sent message: ${message.type.name}');
  }

  /// 断开连接
  Future<void> disconnect() async {
    await _channel?.sink.close();
    _channel = null;
    isConnected.value = false;
  }

  void dispose() {
    disconnect();
    isConnected.dispose();
  }
}

/// 信令服务端 - 采集端使用（监听主控端连接）
class SignalingServer {
  final Logger _logger = Logger();

  final String localDeviceId;
  final int port;

  // 存储客户端连接（虽然通常只有一个主控端）
  final Map<String, WebSocketChannel> _clients = {};

  final ValueNotifier<int> clientCount = ValueNotifier(0);

  // 消息回调
  void Function(String clientId, SignalingMessage message)? onMessage;
  void Function(String clientId)? onClientConnected;
  void Function(String clientId)? onClientDisconnected;

  SignalingServer({
    required this.localDeviceId,
    this.port = 8080,
  });

  /// 启动服务（注意：Dart WebSocket 服务端实现需要 dart:io
  /// 这里使用简化接口，实际项目中用 shelf 或 http package 的 HttpServer）
  Future<bool> start() async {
    // 注意：flutter 移动端不能直接启动 WebSocket 服务端
    // 需要用 dart:io 的 HttpServer + WebSocketTransformer
    // 这里提供接口定义，具体实现看平台
    _logger.i('Starting signaling server on port $port');
    // 实际实现参考示例：
    //
    // final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    // await for (HttpRequest request in server) {
    //   if (request.uri.path == '/ws') {
    //     final socket = await WebSocketTransformer.upgrade(request);
    //     // 处理连接...
    //   }
    // }
    return true;
  }

  /// 向指定客户端发送消息
  void sendTo(String clientId, SignalingMessage message) {
    final channel = _clients[clientId];
    if (channel == null) {
      _logger.w('Client $clientId not found');
      return;
    }
    final json = jsonEncode(message.toJson());
    channel.sink.add(json);
  }

  /// 向所有客户端广播
  void broadcast(SignalingMessage message) {
    final json = jsonEncode(message.toJson());
    for (final channel in _clients.values) {
      channel.sink.add(json);
    }
  }

  /// 停止服务
  Future<void> stop() async {
    for (final channel in _clients.values) {
      await channel.sink.close();
    }
    _clients.clear();
    clientCount.value = 0;
  }

  void dispose() {
    stop();
    clientCount.dispose();
  }
}
