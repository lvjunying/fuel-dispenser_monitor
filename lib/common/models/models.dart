import 'enums.dart';

/// 信令消息
class SignalingMessage {
  final SignalingType type;
  final String? fromDeviceId;
  final String? toDeviceId;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  SignalingMessage({
    required this.type,
    this.fromDeviceId,
    this.toDeviceId,
    this.data = const {},
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory SignalingMessage.fromJson(Map<String, dynamic> json) {
    return SignalingMessage(
      type: _parseType(json['type']),
      fromDeviceId: json['from'],
      toDeviceId: json['to'],
      data: Map<String, dynamic>.from(json['data'] ?? {}),
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['ts'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'from': fromDeviceId,
      'to': toDeviceId,
      'data': data,
      'ts': timestamp.millisecondsSinceEpoch,
    };
  }

  static SignalingType _parseType(String? type) {
    return SignalingType.values.firstWhere(
      (e) => e.name == type,
      orElse: () => SignalingType.ping,
    );
  }
}

/// 设备信息
class DeviceInfo {
  final String deviceId;
  final String name;
  final DeviceType type;
  final String? model;
  final String? ipAddress;
  final bool isOnline;
  final DateTime lastSeen;

  DeviceInfo({
    required this.deviceId,
    required this.name,
    required this.type,
    this.model,
    this.ipAddress,
    this.isOnline = false,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  factory DeviceInfo.fromJson(Map<String, dynamic> json) {
    return DeviceInfo(
      deviceId: json['device_id'],
      name: json['name'] ?? '未知设备',
      type: DeviceType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DeviceType.collector,
      ),
      model: json['model'],
      ipAddress: json['ip'],
      isOnline: json['online'] ?? false,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(json['last_seen'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'device_id': deviceId,
      'name': name,
      'type': type.name,
      'model': model,
      'ip': ipAddress,
      'online': isOnline,
      'last_seen': lastSeen.millisecondsSinceEpoch,
    };
  }

  DeviceInfo copyWith({
    String? deviceId,
    String? name,
    DeviceType? type,
    String? model,
    String? ipAddress,
    bool? isOnline,
    DateTime? lastSeen,
  }) {
    return DeviceInfo(
      deviceId: deviceId ?? this.deviceId,
      name: name ?? this.name,
      type: type ?? this.type,
      model: model ?? this.model,
      ipAddress: ipAddress ?? this.ipAddress,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}

/// 游标卡尺读数
class CaliperReading {
  final double valueMm;
  final double precision;
  final double confidence;
  final DateTime timestamp;

  CaliperReading({
    required this.valueMm,
    required this.precision,
    required this.confidence,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory CaliperReading.fromJson(Map<String, dynamic> json) {
    return CaliperReading(
      valueMm: (json['value_mm'] as num).toDouble(),
      precision: (json['precision'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['ts'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'value_mm': valueMm,
      'precision': precision,
      'confidence': confidence,
      'ts': timestamp.millisecondsSinceEpoch,
    };
  }

  String get displayText {
    if (precision >= 0.1) {
      return '${valueMm.toStringAsFixed(1)} mm';
    } else if (precision >= 0.05) {
      return '${valueMm.toStringAsFixed(2)} mm';
    } else {
      return '${valueMm.toStringAsFixed(2)} mm';
    }
  }
}

/// 设备状态
class DeviceStatus {
  final String deviceId;
  final int batteryLevel;
  final bool isCharging;
  final bool bluetoothConnected;
  final bool flashlightOn;
  final bool caliperRecognitionEnabled;
  final VideoQuality videoQuality;

  DeviceStatus({
    required this.deviceId,
    this.batteryLevel = 100,
    this.isCharging = false,
    this.bluetoothConnected = false,
    this.flashlightOn = false,
    this.caliperRecognitionEnabled = true,
    this.videoQuality = VideoQuality.medium_480p,
  });

  factory DeviceStatus.fromJson(Map<String, dynamic> json) {
    return DeviceStatus(
      deviceId: json['device_id'],
      batteryLevel: json['battery'] ?? 100,
      isCharging: json['charging'] ?? false,
      bluetoothConnected: json['bt_connected'] ?? false,
      flashlightOn: json['flashlight'] ?? false,
      caliperRecognitionEnabled: json['caliper_enabled'] ?? true,
      videoQuality: VideoQuality.values.firstWhere(
        (e) => e.name == json['quality'],
        orElse: () => VideoQuality.medium_480p,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'device_id': deviceId,
      'battery': batteryLevel,
      'charging': isCharging,
      'bt_connected': bluetoothConnected,
      'flashlight': flashlightOn,
      'caliper_enabled': caliperRecognitionEnabled,
      'quality': videoQuality.name,
    };
  }
}
