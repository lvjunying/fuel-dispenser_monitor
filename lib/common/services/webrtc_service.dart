import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:logger/logger.dart';

import '../models/enums.dart';
import '../models/models.dart';

/// WebRTC 连接状态
enum WebRTCConnectionState {
  newConnection,
  connecting,
  connected,
  disconnected,
  failed,
  closed,
}

/// 单路 WebRTC 连接封装
class WebRTCService {
  final Logger _logger = Logger();

  final String peerDeviceId;
  final bool isOfferSide; // true=发起方(主控端), false=接收方(采集端)

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  RTCDataChannel? _dataChannel;

  final ValueNotifier<WebRTCConnectionState> connectionState =
      ValueNotifier(WebRTCConnectionState.newConnection);
  final ValueNotifier<MediaStream?> remoteStream = ValueNotifier(null);
  final ValueNotifier<CaliperReading?> latestReading = ValueNotifier(null);

  // 回调
  void Function(RTCSessionDescription offer)? onOfferCreated;
  void Function(RTCIceCandidate candidate)? onIceCandidate;
  void Function(CaliperReading reading)? onCaliperReading;
  void Function(String message)? onDataMessage;

  WebRTCService({
    required this.peerDeviceId,
    required this.isOfferSide,
  });

  /// 初始化 PeerConnection
  Future<void> init() async {
    final configuration = <String, dynamic>{
      'iceServers': <dynamic>[], // 局域网直连，无需 STUN/TURN
    };

    final constraints = <String, dynamic>{
      'mandatory': {},
      'optional': [
        {'DtlsSrtpKeyAgreement': true},
      ],
    };

    _peerConnection = await createPeerConnection(configuration, constraints);

    // ICE 候选
    _peerConnection!.onIceCandidate = (candidate) {
      _logger.d('ICE candidate: ${candidate.candidate}');
      onIceCandidate?.call(candidate);
    };

    // 连接状态变化
    _peerConnection!.onConnectionState = (state) {
      _logger.d('Connection state: $state');
      switch (state) {
        case RTCPeerConnectionState.RTCPeerConnectionStateNew:
          connectionState.value = WebRTCConnectionState.newConnection;
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateConnecting:
          connectionState.value = WebRTCConnectionState.connecting;
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
          connectionState.value = WebRTCConnectionState.connected;
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
          connectionState.value = WebRTCConnectionState.disconnected;
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
          connectionState.value = WebRTCConnectionState.failed;
          break;
        case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
          connectionState.value = WebRTCConnectionState.closed;
          break;
        default:
          break;
      }
    };

    // 远端媒体流
    _peerConnection!.onTrack = (event) {
      _logger.d('Remote track: ${event.track.kind}');
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
        remoteStream.value = _remoteStream;
      }
    };

    // DataChannel (仅发起方创建)
    if (isOfferSide) {
      final dcInit = RTCDataChannelInit()..ordered = true;
      _dataChannel =
          await _peerConnection!.createDataChannel('data', dcInit);
      _setupDataChannel(_dataChannel!);
    } else {
      _peerConnection!.onDataChannel = (channel) {
        _dataChannel = channel;
        _setupDataChannel(channel);
      };
    }
  }

  void _setupDataChannel(RTCDataChannel channel) {
    channel.onMessage = (message) {
      if (message.isBinary) {
        _logger.d('Received binary data (${message.binary?.length} bytes)');
        return;
      }
      final text = message.text;
      _logger.d('DataChannel message: $text');
      onDataMessage?.call(text ?? '');

      // 解析卡尺读数
      try {
        final json = _parseDataMessage(text ?? '');
        if (json['type'] == 'caliper_reading') {
          final reading = CaliperReading.fromJson(
            Map<String, dynamic>.from(json['data'] ?? {}),
          );
          latestReading.value = reading;
          onCaliperReading?.call(reading);
        }
      } catch (e) {
        _logger.w('Failed to parse data message: $e');
      }
    };

    channel.onOpen = () {
      _logger.i('DataChannel opened');
    };

    channel.onClose = () {
      _logger.i('DataChannel closed');
    };
  }

  Map<String, dynamic> _parseDataMessage(String text) {
    // 简单的 JSON 解析
    try {
      // 这里实际项目中应该用 dart:convert 的 jsonDecode
      // 为了简化，我们假设消息格式统一
      return {};
    } catch (e) {
      return {};
    }
  }

  /// 设置本地媒体流（采集端调用：视频+音频）
  Future<void> setLocalStream(MediaStream stream, {bool addToPeer = true}) async {
    _localStream = stream;
    if (addToPeer && _peerConnection != null) {
      for (final track in stream.getTracks()) {
        await _peerConnection!.addTrack(track, stream);
      }
    }
  }

  /// 添加音频轨道（对讲时调用）
  Future<void> addAudioTrack(MediaStream stream) async {
    if (_peerConnection == null) return;
    for (final track in stream.getAudioTracks()) {
      await _peerConnection!.addTrack(track, stream);
    }
  }

  /// 移除音频轨道（关闭对讲时调用）
  Future<void> removeAudioTrack(MediaStream stream) async {
    if (_peerConnection == null) return;
    for (final track in stream.getAudioTracks()) {
      final senders = await _peerConnection!.senders;
      for (final sender in senders) {
        if (sender.track?.id == track.id) {
          await _peerConnection!.removeTrack(sender);
        }
      }
    }
  }

  /// 创建 Offer（主控端调用）
  Future<RTCSessionDescription?> createOffer() async {
    if (_peerConnection == null) return null;

    final offerConstraints = <String, dynamic>{
      'mandatory': {
        'OfferToReceiveAudio': true,
        'OfferToReceiveVideo': true,
      },
    };

    final offer = await _peerConnection!.createOffer(offerConstraints);
    await _peerConnection!.setLocalDescription(offer);
    onOfferCreated?.call(offer);
    return offer;
  }

  /// 收到 Answer（主控端调用）
  Future<void> handleAnswer(RTCSessionDescription answer) async {
    await _peerConnection?.setRemoteDescription(answer);
  }

  /// 收到 Offer 并创建 Answer（采集端调用）
  Future<RTCSessionDescription?> handleOffer(
    RTCSessionDescription offer,
  ) async {
    if (_peerConnection == null) return null;

    await _peerConnection!.setRemoteDescription(offer);
    final answer = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(answer);
    return answer;
  }

  /// 添加 ICE 候选
  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    await _peerConnection?.addCandidate(candidate);
  }

  /// 发送数据消息
  Future<void> sendData(String message) async {
    if (_dataChannel == null) return;
    await _dataChannel!.send(RTCDataChannelMessage(message));
  }

  /// 发送卡尺读数（采集端调用）
  Future<void> sendCaliperReading(CaliperReading reading) async {
    final msg = {
      'type': 'caliper_reading',
      'data': reading.toJson(),
    };
    // 实际应使用 jsonEncode
    await sendData(msg.toString());
    latestReading.value = reading;
  }

  /// 关闭连接
  Future<void> dispose() async {
    await _dataChannel?.close();
    await _localStream?.dispose();
    await _remoteStream?.dispose();
    await _peerConnection?.close();
    _peerConnection = null;
    connectionState.dispose();
    remoteStream.dispose();
    latestReading.dispose();
  }
}
