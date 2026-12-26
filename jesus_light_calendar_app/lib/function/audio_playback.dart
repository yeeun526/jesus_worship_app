import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'audio.dart';
import 'interruption_function.dart';
import 'phone_service.dart';

enum PlaybackState {
  playing,
  paused,

  /// 끝까지 재생했다. 다시 재생하면 처음부터 나온다.
  ended,

  /// 재생하다가 오류가 났다.
  failed,

  /// 재생기를 닫았다. 잠금화면의 재생 화면도 사라진다.
  closed,
}

/// 음원을 재생하는 일만 한다. 화면이 꺼지거나 다른 앱으로 가도 이어지고,
/// 잠금화면에 재생 화면이 나온다. 한 번에 하나만 쓸 수 있다.
class AudioPlayback {
  AudioPlayback({PhoneService? phone}) : _phone = phone ?? PhoneService();

  /// 앱을 시작할 때 한 번 부른다.
  static Future<void> init() => JustAudioBackground.init(
        androidNotificationChannelId: 'jesus_light.audio',
        androidNotificationChannelName: '음원 재생',
        androidNotificationOngoing: true,
      );

  /// 앞의 재생기를 다 정리하기 전에 새로 만들면 오류가 난다.
  static Future<void> _released = Future.value();

  final PhoneService _phone;
  final _states = StreamController<PlaybackState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _subscriptions = <StreamSubscription<void>>[];

  late final _interruption = InterruptionFunction(
    isPlaying: () => _player?.playing ?? false,
    pause: () => _player?.pause(),
    play: () => _player?.play(),
    isInCall: _phone.isInCall,
  );
  late final AppLifecycleListener _lifecycle;

  AudioPlayer? _player;
  bool _opening = false;
  bool _ended = false;
  bool _disposed = false;

  Stream<PlaybackState> get states => _states.stream;
  Stream<Duration> get positions => _positions.stream;
  Duration get duration => _player?.duration ?? Duration.zero;
  Duration get position =>
      _ended ? duration : _player?.position ?? Duration.zero;

  /// 열어서 바로 재생한다. 열 수 없으면 예외가 난다.
  Future<void> open(
    Audio audio, {
    required double speed,
    required bool repeat,
  }) async {
    _opening = true;
    _ended = false;
    _interruption.cancelResume();
    try {
      final player = _player ?? await _create();
      await player.pause();
      await player
          .setAudioSource(
            AudioSource.uri(
              Uri.parse(audio.url),
              tag: MediaItem(id: audio.id, title: audio.title),
            ),
          )
          .timeout(const Duration(seconds: 30));
      await player.setSpeed(speed);
      await player.setLoopMode(repeat ? LoopMode.one : LoopMode.off);
      if (_disposed) return;
      _opening = false;
      unawaited(player.play()); // 재생이 끝나야 끝나는 일이라 기다리지 않는다.
    } catch (_) {
      await _player?.stop();
      rethrow;
    } finally {
      _opening = false;
    }
  }

  Future<AudioPlayer> _create() async {
    await _released;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    if (_disposed) throw StateError('이미 닫은 재생기');

    // 멈추고 잇는 일은 촬영할 때 규칙이 달라 직접 처리한다.
    final player = _player = AudioPlayer(handleInterruptions: false);
    _subscriptions.addAll([
      player.playerStateStream.listen(_onState),
      player.errorStream.listen((error) {
        if (_opening) return;
        debugPrint('음원 재생 오류: $error');
        _states.add(PlaybackState.failed);
        player.stop();
      }),
      player.positionStream.listen((_) => _positions.add(position)),
      session.interruptionEventStream.listen((event) {
        // 다른 앱의 짧은 알림음에는 휴대폰이 소리만 잠깐 줄인다.
        if (event.type == AudioInterruptionType.duck) return;
        if (event.begin) {
          _interruption.begin(
            // 아이폰은 잠깐인지 끝날 때 알려 준다.
            temporary: event.type == AudioInterruptionType.pause ||
                defaultTargetPlatform == TargetPlatform.iOS,
          );
        } else if (event.type == AudioInterruptionType.pause) {
          _interruption.end();
        } else {
          _interruption.cancelResume();
        }
      }),
      session.becomingNoisyEventStream.listen((_) => _interruption.unplugged()),
    ]);
    _lifecycle = AppLifecycleListener(
      onResume: () async {
        _interruption.stopFilming();
        // 카메라가 가져갔던 소리를 돌려받아, 다음 전화부터 다시 알 수 있게 한다.
        if (player.playing) await session.setActive(true);
      },
      // 앱을 완전히 종료하면 끊는다.
      onDetach: close,
    );
    return player;
  }

  void _onState(PlayerState state) {
    final player = _player;
    if (_opening || player == null) return;
    if (state.processingState == ProcessingState.completed) {
      if (_ended) return;
      // 미리 처음으로 돌려 두면 잠금화면에서 눌러도 처음부터 나온다.
      _ended = true;
      _states.add(PlaybackState.ended);
      player.pause();
      player.seek(Duration.zero);
      return;
    }
    if (state.processingState == ProcessingState.idle) {
      _states.add(PlaybackState.closed);
      return;
    }
    if (state.playing) {
      _ended = false;
      _interruption.cancelResume();
      _states.add(PlaybackState.playing);
    } else {
      _states.add(_ended ? PlaybackState.ended : PlaybackState.paused);
    }
  }

  Future<void> play() async => _player?.play();

  Future<void> pause() async {
    _interruption.cancelResume();
    await _player?.pause();
  }

  Future<void> seek(Duration position) async {
    if (_ended) {
      _ended = false;
      _states.add(PlaybackState.paused);
    }
    await _player?.seek(position);
  }

  Future<void> setSpeed(double speed) async => _player?.setSpeed(speed);

  Future<void> setRepeat(bool on) async =>
      _player?.setLoopMode(on ? LoopMode.one : LoopMode.off);

  /// 재생을 끝내고 잠금화면의 재생 화면도 없앤다.
  Future<void> close() async {
    _interruption.cancelResume();
    await _player?.stop();
  }

  bool get canFilm => _phone.canOpenCamera;

  /// 기본 카메라를 연다. 촬영하는 동안에는 음원이 멈추지 않는다.
  Future<void> openCamera() async {
    _interruption.startFilming();
    try {
      await _phone.openVideoCamera();
    } catch (_) {
      _interruption.stopFilming();
      rethrow;
    }
  }

  void dispose() {
    _disposed = true;
    _interruption.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _states.close();
    _positions.close();
    final player = _player;
    _player = null;
    if (player == null) return;
    _lifecycle.dispose();
    _released = player.dispose().catchError(
          (Object error) => debugPrint('재생기 정리 실패: $error'),
        );
  }
}
