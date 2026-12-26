import 'dart:async';

import 'package:jesus_light_calendar_app/function/audio.dart';
import 'package:jesus_light_calendar_app/function/audio_playback.dart';
import 'package:jesus_light_calendar_app/function/audio_service.dart';
import 'package:jesus_light_calendar_app/function/upload_file.dart';

/// Firebase 없이 음원 목록을 흉내 낸다.
class FakeAudioService implements AudioService {
  FakeAudioService([this.audios = const []]);

  List<Audio> audios;
  bool fails = false;

  /// 있으면 이것이 끝날 때까지 기다린다.
  Completer<void>? gate;
  void Function(double progress)? onProgress;
  final calls = <String>[];

  Future<void> _answer(String call) async {
    calls.add(call);
    await gate?.future;
    if (fails) throw 'offline';
  }

  @override
  Future<List<Audio>> load() async {
    await _answer('load');
    return [...audios];
  }

  @override
  Future<Audio> upload({
    required String title,
    required UploadFile file,
    required void Function(double progress) onProgress,
  }) async {
    this.onProgress = onProgress;
    await _answer('upload $title ${file.name}');
    return Audio(id: 'new', title: title, url: 'new');
  }

  @override
  Future<void> delete(String id) => _answer('delete $id');
}

/// 소리를 내지 않고 재생기를 흉내 낸다.
class FakeAudioPlayback implements AudioPlayback {
  final _states = StreamController<PlaybackState>.broadcast(sync: true);
  final _positions = StreamController<Duration>.broadcast(sync: true);

  bool fails = false;
  bool cameraFails = false;
  bool disposed = false;
  Completer<void>? gate;
  final calls = <String>[];

  @override
  bool canFilm = true;
  @override
  Duration duration = const Duration(minutes: 3, seconds: 18);
  @override
  Duration position = Duration.zero;

  void emit(PlaybackState state) => _states.add(state);
  void moveTo(Duration to) => _positions.add(position = to);

  @override
  Stream<PlaybackState> get states => _states.stream;
  @override
  Stream<Duration> get positions => _positions.stream;

  @override
  Future<void> open(
    Audio audio, {
    required double speed,
    required bool repeat,
  }) async {
    calls.add('open ${audio.id} $speed $repeat');
    await gate?.future;
    if (fails) throw 'broken';
  }

  @override
  Future<void> play() async {
    calls.add('play');
    emit(PlaybackState.playing);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    emit(PlaybackState.paused);
  }

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek ${position.inSeconds}');
    moveTo(position);
  }

  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');

  @override
  Future<void> setRepeat(bool on) async => calls.add('repeat $on');

  @override
  Future<void> close() async {
    calls.add('close');
    emit(PlaybackState.closed);
  }

  @override
  Future<void> openCamera() async {
    calls.add('camera');
    if (cameraFails) throw 'no camera';
  }

  @override
  void dispose() => disposed = true;
}
