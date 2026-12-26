import 'dart:async';

/// 전화, 다른 앱의 소리, 이어폰, 카메라 때문에 음원을 멈추고 잇는 규칙
class InterruptionFunction {
  InterruptionFunction({
    required this.isPlaying,
    required this.pause,
    required this.play,
    required this.isInCall,
    this.callCheckInterval = const Duration(seconds: 1),
  });

  final bool Function() isPlaying;
  final void Function() pause;
  final void Function() play;
  final Future<bool> Function() isInCall;
  final Duration callCheckInterval;

  /// 우리가 멈췄고, 끝나면 다시 재생해야 하는지
  bool _resume = false;
  bool _filming = false;
  Timer? _callCheck;

  /// 전화나 다른 앱이 소리를 가져갔다.
  /// [temporary]면 전화처럼 잠깐이라 돌려받았을 때 이어서 재생한다.
  void begin({required bool temporary}) {
    // 촬영할 때도 카메라가 소리를 가져가지만, 노래에 맞춰 찍을 수 있게 멈추지 않는다.
    if (_filming || !isPlaying()) return;
    pause();
    _resume = temporary;
  }

  /// 소리를 돌려받았다.
  void end() {
    if (_filming || !_resume) return;
    _resume = false;
    play();
  }

  /// 이어폰이 빠졌다. 다시 꽂아도 저절로 재생하지 않는다.
  void unplugged() {
    _resume = false;
    if (isPlaying()) pause();
  }

  /// 사람이 직접 재생하거나 멈췄다.
  void cancelResume() => _resume = false;

  /// 촬영을 시작한다. 카메라가 소리를 가져간 뒤에는 전화가 와도 휴대폰이 알려 주지 않아
  /// 통화 중인지 직접 확인한다.
  void startFilming() {
    _filming = true;
    _callCheck ??= Timer.periodic(callCheckInterval, (_) => _checkCall());
  }

  void stopFilming() {
    _filming = false;
    if (!_resume) _stopCallCheck(); // 통화 중이면 끝날 때까지 확인한다.
  }

  Future<void> _checkCall() async {
    final inCall = await isInCall();
    if (_callCheck == null) return;
    if (inCall && _filming && isPlaying()) {
      pause();
      _resume = true;
    } else if (!inCall && _resume) {
      _resume = false;
      play();
    }
    if (!_filming && !_resume) _stopCallCheck();
  }

  void _stopCallCheck() {
    _callCheck?.cancel();
    _callCheck = null;
  }

  void dispose() => _stopCallCheck();
}
