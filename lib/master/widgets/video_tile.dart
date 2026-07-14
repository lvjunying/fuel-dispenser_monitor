import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../providers/master_provider.dart';
import '../../common/models/models.dart';
import '../../common/models/enums.dart';

/// 单路视频卡片组件
class VideoTile extends StatefulWidget {
  final String deviceId;
  final String deviceName;
  final bool isSelected;
  final VoidCallback onTap;

  const VideoTile({
    super.key,
    required this.deviceId,
    required this.deviceName,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initRenderer();
  }

  Future<void> _initRenderer() async {
    await _renderer.initialize();
    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  @override
  void didUpdateWidget(covariant VideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deviceId != widget.deviceId) {
      // 设备变了，更新视频源
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateStream();
      });
    }
  }

  void _updateStream() {
    final provider = context.read<MasterProvider>();
    final stream = provider.getRemoteStream(widget.deviceId);
    _renderer.srcObject = stream;
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Container(color: Colors.black);
    }

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: widget.isSelected ? Colors.blueAccent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 视频画面
            _buildVideoView(),

            // 左上角：设备名称
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: _isConnected() ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      widget.deviceName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 右上角：红色卡尺读数
            Positioned(
              top: 8,
              right: 8,
              child: _buildReadingOverlay(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoView() {
    final provider = context.watch<MasterProvider>();
    final stream = provider.getRemoteStream(widget.deviceId);

    if (stream == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_off, color: Colors.white30, size: 40),
              SizedBox(height: 8),
              Text(
                '连接中...',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    _renderer.srcObject = stream;
    return RTCVideoView(_renderer);
  }

  Widget _buildReadingOverlay() {
    final provider = context.watch<MasterProvider>();
    final reading = provider.getReading(widget.deviceId);

    if (reading == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          '-- mm',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black60,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.redAccent.withOpacity(0.7), width: 1),
      ),
      child: Text(
        reading.displayText,
        style: const TextStyle(
          color: Colors.redAccent,
          fontSize: 13,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  bool _isConnected() {
    final provider = context.read<MasterProvider>();
    final state = provider.getConnectionState(widget.deviceId);
    return state == WebRTCConnectionState.connected;
  }

  @override
  void dispose() {
    _renderer.dispose();
    super.dispose();
  }
}
