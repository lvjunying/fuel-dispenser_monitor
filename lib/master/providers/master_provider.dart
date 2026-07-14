import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:logger/logger.dart';

import '../../common/models/enums.dart';
import '../../common/models/models.dart';
import '../../common/services/connection_manager.dart';
import '../../common/services/signaling_service.dart';
import '../../common/services/webrtc_service.dart';

/// 主控端状态 Provider
class MasterProvider extends ChangeNotifier {
  final Logger _logger = Logger();

  // 服务
  final ConnectionManager _connManager = ConnectionManager();
  SignalingClient? _signalingClient;

  // 本地音频流（对讲用）
  MediaStream? _localAudioStream;

  // 设备列表
  final List<DeviceInfo> _devices = [];
  String? _selectedDeviceId;
  String? _activeIntercomDeviceId;

  // UI 状态
  GridLayout _gridLayout = GridLayout.single;
  IntercomMode _intercomMode = IntercomMode.ptt;
  bool _isMonitoring = false;
  bool _isListening = true;
  double _volume = 0.8;

  // Getters
  List<DeviceInfo> get devices => List.unmodifiable(_devices);
  int get deviceCount => _devices.length;
  String? get selectedDeviceId => _selectedDeviceId;
  String? get activeIntercomDeviceId => _activeIntercomDeviceId;
  GridLayout get gridLayout => _gridLayout;
  IntercomMode get intercomMode => _intercomMode;
  bool get isMonitoring => _isMonitoring;
  bool get isListening => _isListening;
  double get volume => _volume;
  ConnectionManager get connectionManager => _connManager;

  // 设备ID
  final String _deviceId = 'master_${DateTime.now().millisecondsSinceEpoch}';
  String get deviceId => _deviceId;

  MasterProvider() {
    _init();
  }

  Future<void> _init() async {
    // 初始化渲染器等
  }

  /// 添加设备(DeviceInfo device) {
    final existingIndex = _devices.indexWhere((d) => d.deviceId == device.deviceId);
    if (existingIndex >= 0) {
      _devices[existingIndex] = device.copyWith(isOnline: true);
    } else {
      _devices.add(device);
    }
    _selectedDeviceId ??= device.deviceId;
    notifyListeners();
  }

  /// 移除设备
  void removeDevice(String deviceId) {
    _devices.removeWhere((d) => d.deviceId == deviceId);
    _connManager.removeConnection(deviceId);
    if (_selectedDeviceId == deviceId) {
      _selectedDeviceId = _devices.isNotEmpty ? _devices.first.deviceId : null;
    }
    notifyListeners();
  }

  /// 选择设备
  void selectDevice(String deviceId) {
    _selectedDeviceId = deviceId;
    notifyListeners();
  }

  /// 连接到采集端
  Future<bool> connectToDevice(String ip, int port) async {
    try {
      _logger.i('Connecting to device at $ip:$port');

      // 1. 创建信令客户端连接
      _signalingClient = SignalingClient(localDeviceId: _deviceId);
      _signalingClient!.onMessage = _handleSignalingMessage;
      _signalingClient!.onConnected = () {
        _logger.i('Signaling connected');
      };

      final connected = await _signalingClient!.connect(ip, port);
      if (!connected) return false;

      // 2. 创建 WebRTC 连接
      // （等收到设备信息后再发起连接
      _isMonitoring = true;
      notifyListeners();
      return true;
    } catch (e) {
      _logger.e('Connect error: $e');
      return false;
    }
  }

  /// 处理信令消息
  void _handleSignalingMessage(SignalingMessage message) {
    _logger.d('Received signaling: ${message.type.name}');

    switch (message.type) {
      case SignalingType.device_hello:
        // 采集端发来 hello，添加到设备列表
        final device = DeviceInfo(
          deviceId: message.fromDeviceId ?? 'unknown',
          name: message.data['name'] ?? '采集端',
          type: DeviceType.collector,
          model: message.data['model'],
          isOnline: true,
        );
        添加设备(device);

        // 自动发起 WebRTC 连接
        _initiateWebRTCConnection(device.deviceId);
        break;

      case SignalingType.answer:
        _handleAnswer(message);
        break;

      case SignalingType.ice_candidate:
        _handleIceCandidate(message);
        break;

      case SignalingType.status:
        // 设备状态更新
        break;

      default:
        break;
    }
  }

  /// 发起 WebRTC 连接
  Future<void> _initiateWebRTCConnection(String deviceId) async {
    _logger.i('Initiating WebRTC connection to $deviceId');

    final service = _connManager.createConnection(deviceId);
    await service.init();

    // 监听 ICE 候选，通过信令发送
    service.onIceCandidate = (candidate) {
      _signalingClient?.send(SignalingMessage(
        type: SignalingType.ice_candidate,
        fromDeviceId: _deviceId,
        toDeviceId: deviceId,
        data: {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      ));
    };

    // 监听连接状态
    service.connectionState.addListener(() {
      _logger.d('Connection state: ${service.connectionState.value}');
      notifyListeners();
    });

    // 监听远程流
    service.remoteStream.addListener(() {
      _logger.i('Remote stream received for $deviceId');
      notifyListeners();
    });

    // 监听卡尺读数
    service.onCaliperReading = (reading) {
      _logger.d('Caliper reading from $deviceId: ${reading.valueMm}');
      notifyListeners();
    };

    // 创建 Offer
    final offer = await service.createOffer();
    if (offer != null) {
      _signalingClient?.send(SignalingMessage(
        type: SignalingType.offer,
        fromDeviceId: _deviceId,
        toDeviceId: deviceId,
        data: {
          'type': offer.type,
          'sdp': offer.sdp,
        },
      ));
    }
  }

  void _handleAnswer(SignalingMessage message) {
    final deviceId = message.fromDeviceId;
    if (deviceId == null) return;

    final service = _connManager.getConnection(deviceId);
    if (service == null) return;

    final sdp = message.data['sdp'] as String?;
    final type = message.data['type'] as String?;
    if (sdp == null || type == null) return;

    final answer = RTCSessionDescription(sdp, type);
    service.handleAnswer(answer);
  }

  void _handleIceCandidate(SignalingMessage message) {
    final deviceId = message.fromDeviceId;
    if (deviceId == null) return;

    final service = _connManager.getConnection(deviceId);
    if (service == null) return;

    final candidate = message.data['candidate'] as String?;
    final sdpMid = message.data['sdpMid'] as String?;
    final sdpMLineIndex = message.data['sdpMLineIndex'] as int?;
    if (candidate == null) return;

    final iceCandidate = RTCIceCandidate(
      candidate,
      sdpMid ?? '',
      sdpMLineIndex ?? 0,
    );
    service.addIceCandidate(iceCandidate);
  }

  /// 设置布局
  void setGridLayout(GridLayout layout) {
    _gridLayout = layout;
    notifyListeners();
  }

  /// 切换对讲模式
  void setIntercomMode(IntercomMode mode) {
    _intercomMode = mode;
    notifyListeners();
  }

  /// 开始对讲（全双工模式）
  Future<void> startIntercom(String deviceId) async {
    try {
      // 获取麦克风流
      _localAudioStream ??= await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });

      await _connManager.startIntercom(deviceId, _localAudioStream!);
      _activeIntercomDeviceId = deviceId;

      // 发送对讲开始信令
      _sendToDevice(deviceId, SignalingMessage(
        type: SignalingType.intercom_start,
        fromDeviceId: _deviceId,
        toDeviceId: deviceId,
        data: {'mode': _intercomMode.name},
      ));

      notifyListeners();
    } catch (e) {
      _logger.e('Start intercom error: $e');
    }
  }

  /// 停止对讲
  Future<void> stopIntercom(String deviceId) async {
    if (_localAudioStream != null) {
      await _connManager.stopIntercom(deviceId, _localAudioStream!);
    }
    _activeIntercomDeviceId = null;

    // 发送对讲结束信令
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.intercom_stop,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {},
    ));

    notifyListeners();
  }

  /// PTT 按下
  Future<void> pttPress(String deviceId) async {
    if (_intercomMode != IntercomMode.ptt) return;
    await startIntercom(deviceId);
  }

  /// PTT 松开
  Future<void> pttRelease(String deviceId) async {
    if (_intercomMode != IntercomMode.ptt) return;
    await stopIntercom(deviceId);
  }

  /// 切换监听
  void toggleListening(bool value) {
    _isListening = value;
    // 实际应控制所有远程流的音频轨道启用/禁用
    for (final deviceId in _connManager.connectedDeviceIds) {
      final conn = _connManager.getConnection(deviceId);
      final stream = conn?.remoteStream.value;
      if (stream != null) {
        for (final track in stream.getAudioTracks()) {
          track.enabled = value;
        }
      }
    }
    notifyListeners();
  }

  /// 设置音量
  void setVolume(double value) {
    _volume = value;
    notifyListeners();
  }

  /// 切换摄像头
  void switchCamera(String deviceId) {
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.switch_camera,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {},
    ));
  }

  /// 设置画质
  void setQuality(String deviceId, VideoQuality quality) {
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.set_quality,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {'quality': quality.name},
    ));
  }

  /// 开关闪光灯
  void toggleFlashlight(String deviceId, bool enable) {
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.flashlight,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {'enable': enable},
    ));
  }

  /// 配置卡尺识别
  void configCaliperRecognition(String deviceId, bool enable, CaliperType type) {
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.caliper_config,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {
        'enable': enable,
        'caliper_type': type.name,
      },
    ));
  }

  /// 发送快捷短语
  void sendTtsPhrase(String deviceId, String text) {
    _sendToDevice(deviceId, SignalingMessage(
      type: SignalingType.tts_speak,
      fromDeviceId: _deviceId,
      toDeviceId: deviceId,
      data: {'text': text, 'volume': 1.0, 'rate': 1.0},
    ));
  }

  void _sendToDevice(String deviceId, SignalingMessage message) {
    _signalingClient?.send(message);
  }

  /// 获取指定设备的卡尺读数
  CaliperReading? getReading(String deviceId) {
    return _connManager.getLatestReading(deviceId);
  }

  /// 获取指定设备的远程流
  MediaStream? getRemoteStream(String deviceId) {
    return _connManager.getConnection(deviceId)?.remoteStream.value;
  }

  /// 获取指定设备的连接状态
  WebRTCConnectionState getConnectionState(String deviceId) {
    return _connManager.getConnection(deviceId)?.connectionState.value ??
        WebRTCConnectionState.newConnection;
  }

  @override
  void dispose() {
    _signalingClient?.dispose();
    _connManager.dispose();
    _localAudioStream?.dispose();
    super.dispose();
  }
}
