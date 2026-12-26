import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 휴대폰의 기능을 쓴다. 안드로이드 쪽 코드는 `MainActivity.kt`에 있다.
class PhoneService {
  static const _channel = MethodChannel('jesus_light/phone');

  /// 아이폰은 기본 카메라 앱을 여는 방법이 달라, 실기기에서 확인할 때까지 쓰지 않는다.
  bool get canOpenCamera => defaultTargetPlatform == TargetPlatform.android;

  /// 기본 카메라 앱을 동영상 촬영 상태로 연다. 열지 못하면 예외가 난다.
  Future<void> openVideoCamera() => _channel.invokeMethod('openVideoCamera');

  /// 전화가 오고 있거나 통화 중인지
  Future<bool> isInCall() async =>
      await _channel.invokeMethod<bool>('isInCall') ?? false;
}
