import '../models/enums.dart';
import '../models/models.dart';
import 'webrtc_service.dart';

/// 连接管理器 - 主控端使用，管理多路采集端连接
class ConnectionManager {
  // deviceId -> WebRTCService
  final Map<String, WebRTCService> _connections = {};

  List<String> get connectedDeviceIds => _connections.keys.toList();

  int get connectionCount => _connections.length;

  /// 获取指定设备的 WebRTC 连接
  WebRTCService? getConnection(String deviceId) {
    return _connections[deviceId];
  }

  /// 创建新连接
  WebRTCService createConnection(String deviceId) {
    final service = WebRTCService(
      peerDeviceId: deviceId,
      isOfferSide: true, // 主控端是发起方
    );
    _connections[deviceId] = service;
    return service;
  }

  /// 移除连接
  Future<void> removeConnection(String deviceId) async {
    final service = _connections.remove(deviceId);
    await service?.dispose();
  }

  /// 获取所有远程流
  Map<String, MediaStream> getAllRemoteStreams() {
    final result = <String, MediaStream>{};
    _connections.forEach((deviceId, service) {
      if (service.remoteStream.value != null) {
        result[deviceId] = service.remoteStream.value!;
      }
    });
    return result;
  }

  /// 获取指定设备的最新卡尺读数
  CaliperReading? getLatestReading(String deviceId) {
    return _connections[deviceId]?.latestReading.value;
  }

  /// 获取所有读数
  Map<String, CaliperReading> getAllReadings() {
    final result = <String, CaliperReading>{};
    _connections.forEach((deviceId, service) {
      if (service.latestReading.value != null) {
        result[deviceId] = service.latestReading.value!;
      }
    });
    return result;
  }

  /// 向指定设备发送对讲音频
  Future<void> startIntercom(String deviceId, MediaStream audioStream) async {
    final conn = _connections[deviceId];
    if (conn != null) {
      await conn.addAudioTrack(audioStream);
    }
  }

  /// 停止对讲
  Future<void> stopIntercom(String deviceId, MediaStream audioStream) async {
    final conn = _connections[deviceId];
    if (conn != null) {
      await conn.removeAudioTrack(audioStream);
    }
  }

  /// 关闭所有连接
  Future<void> dispose() async {
    for (final service in _connections.values) {
      await service.dispose();
    }
    _connections.clear();
  }
}
