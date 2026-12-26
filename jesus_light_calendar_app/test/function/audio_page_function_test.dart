import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_light_calendar_app/function/audio.dart';
import 'package:jesus_light_calendar_app/function/audio_page_function.dart';
import 'package:jesus_light_calendar_app/function/audio_playback.dart';
import 'package:jesus_light_calendar_app/function/interruption_function.dart';
import 'package:jesus_light_calendar_app/function/upload_file.dart';

import '../fake_audio.dart';

const a = Audio(id: 'a', title: '기쁨의 노래', url: 'a');
const b = Audio(id: 'b', title: 'Little Light', url: 'b');
const mb = 1024 * 1024;

UploadFile file(String name, [int size = mb]) =>
    UploadFile(path: name, name: name, size: size);

void main() {
  late FakeAudioService service;
  late FakeAudioPlayback playback;
  late AudioPageFunction function;

  setUp(() async {
    service = FakeAudioService([a, b]);
    playback = FakeAudioPlayback();
    function = AudioPageFunction(service: service, playback: playback);
    await function.load();
  });

  group('목록', () {
    test('불러오는 중, 실패, 성공을 나눈다', () async {
      service.gate = Completer();
      service.fails = true;
      final loading = function.load();
      expect(function.loading, isTrue);
      service.gate!.complete();
      await loading;
      expect((function.loading, function.loadFailed), (false, true));

      service.fails = false;
      await function.load();
      expect(function.loadFailed, isFalse);
      expect(function.audios, [a, b]);
    });

    test('제목의 일부로 찾고 대소문자와 앞뒤 빈칸은 가리지 않는다', () {
      function.search(' light ');
      expect(function.audios, [b]);
      function.search('없는 제목');
      expect(function.audios, isEmpty);
      function.search('');
      expect(function.audios, [a, b]);
    });

    test('검색하는 중에 올려도 검색 결과가 그대로다', () async {
      function.search('light');
      expect(await function.upload('새 노래', file('x.mp3')), isTrue);
      expect(function.audios, [b]);
      function.search('');
      expect(function.audios.first.title, '새 노래');
    });
  });

  group('재생', () {
    test('여는 동안에는 플레이어 없이 기다리고, 열리면 바로 재생한다', () async {
      playback.gate = Completer();
      final opening = function.open(a);
      expect((function.opening, function.current), (true, null));
      playback.gate!.complete();
      await opening;
      expect((function.playing, function.current), (true, a));
    });

    test('재생할 수 없는 음원도 플레이어가 나와 지울 수 있다', () async {
      playback.fails = true;
      await function.open(a);
      expect((function.playFailed, function.current), (true, a));
      expect(await function.delete(a), isTrue);
      expect(function.current, isNull);
    });

    test('재생하다가 오류가 나서 닫혀도 안내가 남는다', () async {
      await function.open(a);
      playback.emit(PlaybackState.failed);
      playback.emit(PlaybackState.closed);
      expect((function.playFailed, function.current), (true, a));
    });

    test('끝까지 재생하면 재생 버튼으로 바뀌고, 한 번 누르면 다시 재생한다', () async {
      await function.open(a);
      playback.emit(PlaybackState.ended);
      expect(function.playing, isFalse);
      function.togglePlay();
      expect(playback.calls.last, 'play');
    });

    test('배속과 반복은 음원을 바꿔도 이어진다', () async {
      await function.open(a);
      function.setSpeed(0.7);
      function.toggleRepeat();
      await function.open(b);
      expect(playback.calls.last, 'open b 0.7 true');
    });

    test('잠금화면에서 닫으면 플레이어도 닫힌다', () async {
      await function.open(a);
      playback.emit(PlaybackState.closed);
      expect(function.current, isNull);
    });

    test('페이지를 나가면 재생기를 정리한다', () {
      function.dispose();
      expect(playback.disposed, isTrue);
    });
  });

  group('올리기와 삭제', () {
    test('진행률을 알리고 새 음원을 맨 위에 넣는다', () async {
      service.gate = Completer();
      final uploading = function.upload(' 새 노래 ', file('x.mp3'));
      expect(function.uploadProgress, 0);
      service.onProgress!(0.45);
      expect(function.uploadProgress, 0.45);
      service.gate!.complete();
      expect(await uploading, isTrue);
      expect(function.uploadProgress, isNull);
      expect(service.calls.last, 'upload 새 노래 x.mp3');
      expect(function.audios.first.title, '새 노래');
    });

    test('올리지 못하면 목록이 그대로다', () async {
      service.fails = true;
      expect(await function.upload('새 노래', file('x.mp3')), isFalse);
      expect(function.uploadProgress, isNull);
      expect(function.audios, [a, b]);
    });

    test('삭제하지 못하면 멈춘 채로 목록과 플레이어가 남는다', () async {
      await function.open(a);
      service.fails = true;
      expect(await function.delete(a), isFalse);
      expect(function.audios, [a, b]);
      expect((function.current, function.playing), (a, false));
    });

    test('올리는 중에 페이지를 나가도 오류가 나지 않는다', () async {
      service.gate = Completer();
      final uploading = function.upload('새 노래', file('x.mp3'));
      function.dispose();
      service.gate!.complete();
      expect(await uploading, isTrue);
    });
  });

  group('파일 확인', () {
    test('형식은 대소문자를 가리지 않고, 다른 형식은 막는다', () {
      expect(UploadLimit.audio.errorOf(file('a.MP3')), isNull);
      expect(UploadLimit.audio.errorOf(file('a.flac')), isNull);
      expect(UploadLimit.audio.errorOf(file('a.m4a')), isNull);
      expect(
        UploadLimit.audio.errorOf(file('a.mp4')),
        startsWith('지원하지 않는 파일 형식입니다.'),
      );
      expect(UploadLimit.audio.errorOf(file('mp3')), isNotNull);
    });

    test('50MB까지 올릴 수 있다', () {
      expect(UploadLimit.audio.errorOf(file('a.mp3', 50 * mb)), isNull);
      expect(
        UploadLimit.audio.errorOf(file('a.mp3', 50 * mb + 1)),
        '50MB까지 올릴 수 있습니다.\n더 작은 파일을 선택해 주세요.',
      );
    });

    test('시간은 1시간이 넘으면 시까지 보여준다', () {
      expect(formatDuration(const Duration(seconds: 80)), '01:20');
      expect(formatDuration(const Duration(minutes: 65)), '1:05:00');
    });
  });

  group('전화, 이어폰, 촬영', () {
    late bool playing;
    late bool inCall;
    late InterruptionFunction interruption;

    setUp(() {
      playing = true;
      inCall = false;
      interruption = InterruptionFunction(
        isPlaying: () => playing,
        pause: () => playing = false,
        play: () => playing = true,
        isInCall: () async => inCall,
      );
    });

    test('전화가 오면 멈췄다가 끊으면 이어진다', () {
      interruption.begin(temporary: true);
      expect(playing, isFalse);
      interruption.end();
      expect(playing, isTrue);
    });

    test('멈춰 둔 음원은 통화가 끝나도 재생하지 않는다', () {
      playing = false;
      interruption.begin(temporary: true);
      interruption.end();
      expect(playing, isFalse);
    });

    test('다른 앱에서 음악을 틀면 멈추고 저절로 이어지지 않는다', () {
      interruption.begin(temporary: false);
      interruption.end();
      expect(playing, isFalse);
    });

    test('이어폰이 빠지면 멈추고 저절로 이어지지 않는다', () {
      interruption.unplugged();
      interruption.end();
      expect(playing, isFalse);
    });

    testWidgets('촬영하는 동안에는 카메라가 소리를 가져가도 멈추지 않는다', (tester) async {
      interruption.startFilming();
      interruption.begin(temporary: false);
      await tester.pump(const Duration(seconds: 3));
      expect(playing, isTrue);

      interruption.stopFilming();
      interruption.begin(temporary: true);
      expect(playing, isFalse);
    });

    testWidgets('촬영 중에 온 전화에는 멈추고, 앱으로 먼저 돌아와도 끊으면 이어진다', (tester) async {
      interruption.startFilming();
      inCall = true;
      await tester.pump(const Duration(seconds: 1));
      expect(playing, isFalse);

      interruption.stopFilming();
      await tester.pump(const Duration(seconds: 2));
      expect(playing, isFalse);

      inCall = false;
      await tester.pump(const Duration(seconds: 1));
      expect(playing, isTrue);
      // 끝나면 확인도 멈춘다. 타이머가 남으면 테스트가 실패한다.
    });
  });
}
