// ignore_for_file: constant_identifier_names

/// 信令消息类型
enum SignalingType {
  /// 采集端上线广播
  device_hello,

  /// 请求设备列表
  device_list,

  /// WebRTC Offer
  offer,

  /// WebRTC Answer
  answer,

  /// ICE 候选
  ice_candidate,

  /// 切换摄像头
  switch_camera,

  /// 设置画质
  set_quality,

  /// 闪光灯控制
  flashlight,

  /// 游标卡尺读数
  caliper_reading,

  /// 卡尺识别配置
  caliper_config,

  /// 开启对讲
  intercom_start,

  /// 结束对讲
  intercom_stop,

  /// 对讲状态同步
  intercom_status,

  /// 快捷短语 TTS 播报
  tts_speak,

  /// 设备状态推送
  status,

  /// 心跳
  ping,
  pong,
}

/// 设备类型
enum DeviceType {
  /// 采集端
  collector,

  /// 主控端
  master,
}

/// 对讲模式
enum IntercomMode {
  /// 全双工
  full_duplex,

  /// 按住说话
  ptt,
}

/// 卡尺类型
enum CaliperType {
  /// 0.02mm 50分度
  precision_0_02,

  /// 0.05mm 20分度
  precision_0_05,

  /// 0.1mm 10分度
  precision_0_1,

  /// 数显卡尺
  digital,
}

extension CaliperTypeExtension on CaliperType {
  double get precision {
    switch (this) {
      case CaliperType.precision_0_02:
        return 0.02;
      case CaliperType.precision_0_05:
        return 0.05;
      case CaliperType.precision_0_1:
        return 0.1;
      case CaliperType.digital:
        return 0.01;
    }
  }

  String get label {
    switch (this) {
      case CaliperType.precision_0_02:
        return '0.02mm (50分度)';
      case CaliperType.precision_0_05:
        return '0.05mm (20分度)';
      case CaliperType.precision_0_1:
        return '0.1mm (10分度)';
      case CaliperType.digital:
        return '数显卡尺 0.01mm';
    }
  }
}

/// 视频质量
enum VideoQuality {
  low_360p,
  medium_480p,
  high_720p,
}

extension VideoQualityExtension on VideoQuality {
  int get width {
    switch (this) {
      case VideoQuality.low_360p:
        return 640;
      case VideoQuality.medium_480p:
        return 854;
      case VideoQuality.high_720p:
        return 1280;
    }
  }

  int get height {
    switch (this) {
      case VideoQuality.low_360p:
        return 360;
      case VideoQuality.medium_480p:
        return 480;
      case VideoQuality.high_720p:
        return 720;
    }
  }

  int get bitrate {
    switch (this) {
      case VideoQuality.low_360p:
        return 500000;
      case VideoQuality.medium_480p:
        return 800000;
      case VideoQuality.high_720p:
        return 1500000;
    }
  }

  String get label {
    switch (this) {
      case VideoQuality.low_360p:
        return '流畅 360P';
      case VideoQuality.medium_480p:
        return '标准 480P';
      case VideoQuality.high_720p:
        return '高清 720P';
    }
  }
}

/// 布局模式
enum GridLayout {
  single, // 单画面
  grid_2x2, // 四宫格
  grid_3x3, // 九宫格
}

extension GridLayoutExtension on GridLayout {
  int get count {
    switch (this) {
      case GridLayout.single:
        return 1;
      case GridLayout.grid_2x2:
        return 4;
      case GridLayout.grid_3x3:
        return 9;
    }
  }

  String get label {
    switch (this) {
      case GridLayout.single:
        return '单画面';
      case GridLayout.grid_2x2:
        return '四宫格';
      case GridLayout.grid_3x3:
        return '九宫格';
    }
  }
}
