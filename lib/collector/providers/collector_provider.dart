import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:logger/logger.dart';

import '../../common/models/enums.dart';
import '../../common/models/models.dart';
import '../../common/services/caliper_recognition_service.dart';
import '../../common/services/webrtc_service.dart';

/// 采集端状态 Provider
class CollectorProvider extends ChangeNotifier {
  final Logger _logger = Logger();

  // 服务
  final CaliperRecognitionService _caliperService = CaliperRecognitionService();
  WebRTCService? _webrtcService;

  // 本地媒体
  MediaStream? _localStream;
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();

  // 状态
  bool _isServerRunning = false;
  bool _isCameraOn = false;
  bool _isCaliperRecognitionEnabled = true;
  bool _isFlashlightOn = false;
  bool _isIntercomActive = false;
  IntercomMode _intercomMode = IntercomMode.ptt;
  VideoQuality _videoQuality = VideoQuality.medium_480p;
  CaliperType _caliperType = CaliperType.precision_0_02;

  // 设备信息
  String _deviceId = '';
  String _deviceName = '采集端-1';

  // 连接状态
  bool _hasMasterConnection = false;
  String? _masterDeviceId;

  // Getters
  bool get isServerRunning => _isServerRunning;
  bool get isCameraOn => _isCameraOn;
  bool get isCaliperRecognitionEnabled => _isCaliperRecognitionEnabled;
  bool get isFlashlightOn => _isFlashlightOn;
  bool get isIntercomActive => _isIntercomActive;
  IntercomMode get intercomMode => _intercomMode;
  VideoQuality get videoQuality => _videoQuality;
  CaliperType get caliperType => _caliperType;
  String get deviceId => _deviceId;
  String get deviceName => _deviceName;
  bool get hasMasterConnection => _hasMasterConnection;
  String? get masterDeviceId => _masterDeviceId;

  CaliperReading? get latestReading => _caliperService.latestReading.value;
  ValueListenable<CaliperReading?> get latestReadingNotifier =>
      _caliperService.latestReading;

  WebRTCConnectionState get connectionState =>
      _webrtcService?.connectionState.value ??
      WebRTCConnectionState.newConnection;

  ValueListenable<WebRTCConnectionState> get connectionStateNotifier =>
      _webrtcService?.connectionState ??
      ValueNotifier(WebRTCConnectionState.newConnection);

  CollectorProvider() {
    _init();
  }

  Future<void> _init() async {
    await localRenderer.initialize();
    _deviceId = 'collector_${DateTime.now().millisecondsSinceEpoch}';
    _caliperService.setCaliperType(_caliperType);

    // 监听卡尺读数变化，通过 WebRTC 数据通道发送给主控端
    _caliperService.latestReading.addListener(_onReadingChanged);
  }

  void _onReadingChanged() {
    final reading = _caliperService.latestReading.value;
    if (reading != null && _webrtcService != null) {
      // 通过 DataChannel 发送读数
      final msg = jsonEncode({
        'type': 'caliper_reading',
        'data': reading.toJson(),
      });
      _webrtcService!.sendData(msg);
    }
    notifyListeners();
  }

  /// 开启摄像头
  Future<bool> startCamera() async {
    try {
      final constraints = <String, dynamic>{
        'audio': true,
        'video': {
          'facingMode': 'environment',
          'width': {'ideal': _videoQuality.width},
          'height': {'ideal': _videoQuality.height},
        },
      };

      _localStream = await navigator.mediaDevices.getUserMedia(constraints);
      localRenderer.srcObject = _localStream;
      _isCameraOn = true;

      // 启动卡尺识别
      if (_isCaliperRecognitionEnabled) {
        _caliperService.start();
      }

      _logger.i('Camera started, resolution: ${_videoQuality.label}');
      notifyListeners();
      return true;
    } catch (e) {
      _logger.e('Failed to start camera: $e');
      return false;
    }
  }

  /// 关闭摄像头
  Future<void> stopCamera() async {
    await _localStream?.dispose();
    _localStream = null;
    localRenderer.srcObject = null;
    _isCameraOn = false;
    _caliperService.stop();
    notifyListeners();
  }

  /// 切换前后摄像头
  Future<void> switchCamera() async {
    if (_localStream == null) return;

    final videoTrack = _localStream!.getVideoTracks().first;
    await Helper.switchCamera(videoTrack);
    notifyListeners();
  }

  /// 切换闪光灯
  Future<void> toggleFlashlight() async {
    if (_localStream == null) return;

    final videoTrack = _localStream!.getVideoTracks().first;
    _isFlashlightOn = !_isFlashlightOn;

    try {
      await videoTrack.enableTorch(_isFlashlightOn);
    } catch (e) {
      _logger.w('Torch not supported: $e');
    }
    notifyListeners();
  }

  /// 设置视频质量
  Future<void> setVideoQuality(VideoQuality quality) async {
    _videoQuality = quality;
    notifyListeners();

    // 如果摄像头已开启，重新设置分辨率
    if (_isCameraOn && _localStream != null) {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'width': {'ideal': quality.width},
        'height': {'ideal': quality.height},
      });
    }
  }

  /// 开关卡尺识别
  void toggleCaliperRecognition(bool enabled) {
    _isCaliperRecognitionEnabled = enabled;
    if (enabled) {
      _caliperService.start();
    } else {
      _caliperService.stop();
    }
    notifyListeners();
  }

  /// 设置卡尺类型
  void setCaliperType(CaliperType type) {
    _caliperType = type;
    _caliperService.setCaliperType(type);
    notifyListeners();
  }

  /// 开始对讲
  Future<void> startIntercom(IntercomMode mode) async {
    _intercomMode = mode;
    _isIntercomActive = true;

    // 全双工模式下，确保麦克风一直开启
    if (mode == IntercomMode.full_duplex && _localStream != null) {
      // 确保音频轨道已添加
      await _webrtcService?.addAudioTrack(_localStream!);
    }

    notifyListeners();
  }

  /// 停止对讲
  Future<void> stopIntercom() async {
    _isIntercomActive = false;

    // PTT 模式下移除音频轨道
    if (_intercomMode == IntercomMode.ptt && _localStream != null) {
      await _webrtcService?.removeAudioTrack(_localStream!);
    }

    notifyListeners();
  }

  /// 处理来自主控端的信令消息
  Future<void> handleSignalingMessage(SignalingMessage message) async {
    _logger.d('Received signaling: ${message.type.name}');

    switch (message.type) {
      case SignalingType.offer:
        await _handleOffer(message);
        break;
      case SignalingType.ice_candidate:
        await _handleIceCandidate(message);
        break;
      case SignalingType.switch_camera:
        await switchCamera();
        break;
      case SignalingType.set_quality:
        final quality = VideoQuality.values.firstWhere(
          (e) => e.name == message.data['quality'],
          orElse: () => VideoQuality.medium_480p,
        );
        await setVideoQuality(quality);
        break;
      case SignalingType.flashlight:
        _isFlashlightOn = message.data['enable'] == true;
        notifyListeners();
        break;
      case SignalingType.caliper_config:
        final enabled = message.data['enable'] == true;
        toggleCaliperRecognition(enabled);
        if (message.data['caliper_type'] != null) {
          final type = CaliperType.values.firstWhere(
            (e) => e.name == message.data['caliper_type'],
            orElse: () => CaliperType.precision_0_02,
          );
          setCaliperType(type);
        }
        break;
      case SignalingType.intercom_start:
        final mode = IntercomMode.values.firstWhere(
          (e) => e.name == message.data['mode'],
          orElse: () => IntercomMode.ptt,
        );
        await startIntercom(mode);
        break;
      case SignalingType.intercom_stop:
        await stopIntercom();
        break;
      default:
        break;
    }
  }

  Future<void> _handleOffer(SignalingMessage message) async {
    final sdp = message.data['sdp'] as String?;
    final type = message.data['type'] as String?;
    if (sdp == null || type == null) return;

    final offer = RTCSessionDescription(sdp, type);

    // 创建 WebRTC 服务（如果不存在）
    _webrtcService ??= WebRTCService(
      peerDeviceId: message.fromDeviceId ?? 'master',
      isOfferSide: false, // 采集端是接收方
    );

    await _webrtcService!.init();

    // 添加本地视频流
    if (_localStream != null) {
      await _webrtcService!.setLocalStream(_localStream!);
    }

    // 处理 Offer 并返回 Answer
    final answer = await _webrtcService!.handleOffer(offer);
    if (answer != null) {
      _logger.i('Created answer, sending back to master');
      // answer 通过信令通道发送回主控端
      // 实际实现中调用 signaling service
    }

    _hasMasterConnection = true;
    _masterDeviceId = message.fromDeviceId;
    notifyListeners();
  }

  Future<void> _handleIceCandidate(SignalingMessage message) async {
    final candidate = message.data['candidate'] as String?;
    final sdpMid = message.data['sdpMid'] as String?;
    final sdpMLineIndex = message.data['sdpMLineIndex'] as int?;

    if (candidate == null) return;

    final iceCandidate = RTCIceCandidate(
      candidate,
      sdpMid ?? '',
      sdpMLineIndex ?? 0,
    );

    await _webrtcService?.addIceCandidate(iceCandidate);
  }

  /// 设置设备名称
  void setDeviceName(String name) {
    _deviceName = name;
    notifyListeners();
  }

  @override
  void dispose() {
    _caliperService.latestReading.removeListener(_onReadingChanged);
    _caliperService.dispose();
    _webrtcService?.dispose();
    _localStream?.dispose();
    localRenderer.dispose();
    super.dispose();
  }
}
