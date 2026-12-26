import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio.dart';
import 'audio_playback.dart';
import 'audio_service.dart';
import 'upload_file.dart';

/// 음원과 영상에서 고를 수 있는 배속
const playbackSpeeds = [0.25, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.25];

/// 음원 페이지의 기능
class AudioPageFunction extends ChangeNotifier {
  AudioPageFunction({AudioService? service, AudioPlayback? playback})
      : _service = service ?? AudioService(),
        _playback = playback ?? AudioPlayback() {
    _stateSubscription = _playback.states.listen(_onState);
  }

  final AudioService _service;
  final AudioPlayback _playback;
  late final StreamSubscription<void> _stateSubscription;

  List<Audio>? _audios;
  bool _loadFailed = false;
  String _query = '';

  Audio? _current;
  PlaybackState _state = PlaybackState.closed;
  bool _opening = false;
  double _speed = 1;
  bool _repeat = false;

  double? _uploadProgress;
  bool _deleting = false;
  bool _disposed = false;

  // ── 목록 ──

  bool get loadFailed => _loadFailed;
  bool get loading => !_loadFailed && _audios == null;
  bool get searching => _query.isNotEmpty;

  /// 제목에 검색어가 들어간 음원
  List<Audio> get audios => [
        for (final audio in _audios ?? const <Audio>[])
          if (audio.title.toLowerCase().contains(_query)) audio,
      ];

  Future<void> load() async {
    _loadFailed = false;
    _audios = null;
    _notify();
    try {
      _audios = await _service.load();
    } catch (error) {
      debugPrint('음원 불러오기 실패: $error');
      _loadFailed = true;
    }
    _notify();
  }

  void search(String text) {
    _query = text.trim().toLowerCase();
    _notify();
  }

  // ── 재생 ──

  /// 플레이어에 나오는 음원. 없으면 플레이어를 보여주지 않는다.
  Audio? get current => _opening ? null : _current;
  bool get opening => _opening;
  bool get playing => _state == PlaybackState.playing;
  bool get playFailed => _state == PlaybackState.failed;
  double get speed => _speed;
  bool get repeat => _repeat;
  Duration get duration => _playback.duration;
  Duration get position => _playback.position;
  Stream<Duration> get positions => _playback.positions;

  void _onState(PlaybackState state) {
    if (_opening) return;
    // 오류가 나서 닫힌 것이면 안내를 남겨 둔다.
    if (state == PlaybackState.closed) {
      if (playFailed) return;
      _current = null;
    }
    _state = state;
    _notify();
  }

  Future<void> open(Audio audio) async {
    if (_opening) return;
    _current = audio;
    _opening = true;
    _notify();
    try {
      await _playback.open(audio, speed: _speed, repeat: _repeat);
      _state = PlaybackState.playing;
    } catch (error) {
      debugPrint('음원 열기 실패: $error');
      _state = PlaybackState.failed;
    }
    _opening = false;
    _notify();
  }

  void togglePlay() => playing ? _playback.pause() : _playback.play();

  Future<void> seek(Duration position) => _playback.seek(position);

  void setSpeed(double speed) {
    _speed = speed;
    _playback.setSpeed(speed);
    _notify();
  }

  void toggleRepeat() {
    _repeat = !_repeat;
    _playback.setRepeat(_repeat);
    _notify();
  }

  // ── 촬영 ──

  bool get canFilm => _playback.canFilm;

  /// 실패하면 false
  Future<bool> openCamera() async {
    try {
      await _playback.openCamera();
      return true;
    } catch (error) {
      debugPrint('카메라 열기 실패: $error');
      return false;
    }
  }

  // ── 올리기와 삭제 ──

  /// 올리는 중이면 0부터 1까지
  double? get uploadProgress => _uploadProgress;
  bool get deleting => _deleting;

  /// 실패하면 false. 올리는 동안 페이지를 나가도 끝까지 올린다.
  Future<bool> upload(String title, UploadFile file) async {
    _uploadProgress = 0;
    _notify();
    try {
      final audio = await _service.upload(
        title: title.trim(),
        file: file,
        onProgress: (progress) {
          _uploadProgress = progress;
          _notify();
        },
      );
      _audios = [audio, ...?_audios];
      return true;
    } catch (error) {
      debugPrint('음원 올리기 실패: $error');
      return false;
    } finally {
      _uploadProgress = null;
      _notify();
    }
  }

  /// 실패하면 false. 음원은 목록에 그대로 남는다.
  Future<bool> delete(Audio audio) async {
    _deleting = true;
    _notify();
    try {
      unawaited(_playback.pause());
      await _service.delete(audio.id);
      _audios = [
        for (final other in _audios ?? const <Audio>[])
          if (other.id != audio.id) other,
      ];
      _current = null;
      _state = PlaybackState.closed;
      if (!_disposed) unawaited(_playback.close());
      return true;
    } catch (error) {
      debugPrint('음원 삭제 실패: $error');
      return false;
    } finally {
      _deleting = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stateSubscription.cancel();
    _playback.dispose();
    super.dispose();
  }
}
