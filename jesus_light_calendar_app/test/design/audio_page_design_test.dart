import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_light_calendar_app/design/audio_page_design.dart';
import 'package:jesus_light_calendar_app/design/theme_design.dart';
import 'package:jesus_light_calendar_app/function/audio.dart';
import 'package:jesus_light_calendar_app/function/audio_page_function.dart';
import 'package:jesus_light_calendar_app/function/upload_file.dart';
import 'package:jesus_light_calendar_app/function/user_provider.dart';
import 'package:provider/provider.dart';

import '../fake_audio.dart';

void main() {
  late FakeAudioService service;
  late FakeAudioPlayback playback;
  UploadFile? picked;

  setUp(() {
    service = FakeAudioService(const [
      Audio(id: 'a', title: '기쁨의 노래', url: 'a'),
      Audio(id: 'b', title: '작은 빛', url: 'b'),
    ]);
    playback = FakeAudioPlayback();
    picked = const UploadFile(path: 'x', name: 'x.mp3', size: 6500000);
  });

  Future<void> open(
    WidgetTester tester, {
    String role = 'admin',
    Size size = const Size(390, 800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => UserProvider()..role = role,
        child: MaterialApp(
          theme: appTheme(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AudioPage(
                    function: AudioPageFunction(
                      service: service,
                      playback: playback,
                    ),
                    pickFile: (_) async => picked,
                  ),
                ),
              ),
              child: const Text('캘린더'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('캘린더'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> play(WidgetTester tester, [String title = '기쁨의 노래']) async {
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  testWidgets('교사에게만 추가와 삭제 버튼이 보인다', (tester) async {
    await open(tester);
    await play(tester);
    expect(find.byTooltip('음원 추가'), findsOneWidget);
    expect(find.byTooltip('음원 삭제'), findsOneWidget);
    expect(find.byTooltip('카메라 열기'), findsOneWidget);
  });

  testWidgets('학생은 듣기만 할 수 있다', (tester) async {
    await open(tester, role: 'student');
    await play(tester);
    expect(find.byTooltip('음원 추가'), findsNothing);
    expect(find.byTooltip('음원 삭제'), findsNothing);
    expect(find.byTooltip('일시정지'), findsOneWidget);
    expect(find.byTooltip('카메라 열기'), findsOneWidget);
  });

  testWidgets('불러오는 중에는 음원이 없다고 하지 않는다', (tester) async {
    service.gate = Completer();
    await open(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('등록된 음원이 없습니다.'), findsNothing);

    service.audios = [];
    service.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('등록된 음원이 없습니다.'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 다시 시도할 수 있다', (tester) async {
    service.fails = true;
    await open(tester);
    expect(find.text('음원을 불러오지 못했습니다.'), findsOneWidget);
    service.fails = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('작은 빛'), findsOneWidget);
  });

  testWidgets('검색 결과가 없으면 알린다', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '작은');
    await tester.pump();
    expect(find.text('기쁨의 노래'), findsNothing);
    await tester.enterText(find.byType(TextField), '없음');
    await tester.pump();
    expect(find.text('검색 결과가 없습니다.'), findsOneWidget);
  });

  testWidgets('여는 동안 스피너만 보이고, 열리면 바로 재생한다', (tester) async {
    playback.gate = Completer();
    await open(tester);
    await tester.tap(find.text('기쁨의 노래'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byTooltip('일시정지'), findsNothing);
    playback.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byTooltip('일시정지'), findsOneWidget);

    playback.moveTo(const Duration(seconds: 80));
    await tester.pump();
    expect(find.text('01:20 / 03:18'), findsOneWidget);
  });

  testWidgets('실행바를 끌면 손을 뗀 곳으로 옮긴다', (tester) async {
    await open(tester);
    await play(tester);
    await tester.tapAt(tester.getCenter(find.byType(Slider)));
    await tester.pump();
    expect(playback.calls.last, 'seek 99');
  });

  testWidgets('배속 8개를 밀어서 고를 수 있다', (tester) async {
    await open(tester);
    await play(tester);
    expect(find.text('1.0x').hitTestable(), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('0.25x'),
      -80,
      scrollable: find.ancestor(
        of: find.text('1.0x'),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('0.25x'));
    await tester.pumpAndSettle();
    expect(playback.calls.last, 'speed 0.25');
    expect(find.text('0.25x').hitTestable(), findsOneWidget);
  });

  testWidgets('반복 버튼을 켜고 끈다', (tester) async {
    await open(tester);
    await play(tester);
    await tester.tap(find.byTooltip('한 곡 반복'));
    await tester.tap(find.byTooltip('한 곡 반복'));
    expect(playback.calls.sublist(1), ['repeat true', 'repeat false']);
  });

  testWidgets('재생할 수 없으면 플레이어에서 알리고 교사는 지울 수 있다', (tester) async {
    playback.fails = true;
    await open(tester);
    await play(tester);
    expect(find.text('음원을 재생할 수 없습니다. 파일을 확인해 주세요.'), findsOneWidget);
    expect(find.byTooltip('음원 삭제'), findsOneWidget);
  });

  testWidgets('제목을 보여주며 묻고, 취소하면 지우지 않는다', (tester) async {
    await open(tester);
    await play(tester);
    await tester.tap(find.byTooltip('음원 삭제'));
    await tester.pumpAndSettle();
    expect(find.text('“기쁨의 노래” 음원을 삭제하시겠습니까?'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(service.calls, ['load']);

    await tester.tap(find.byTooltip('음원 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('음원 삭제 완료'), findsOneWidget);
    expect(find.text('기쁨의 노래'), findsNothing);
  });

  testWidgets('삭제하지 못하면 알리고 목록에 남긴다', (tester) async {
    await open(tester);
    await play(tester);
    service.fails = true;
    await tester.tap(find.byTooltip('음원 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('음원을 삭제하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('기쁨의 노래'), findsWidgets);
  });

  testWidgets('제목과 파일이 모두 있어야 올릴 수 있다', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('음원 추가'));
    await tester.pumpAndSettle();
    bool ready() =>
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '확인'))
            .onPressed !=
        null;
    expect(ready(), isFalse);
    await tester.tap(find.text('파일 선택'));
    await tester.pumpAndSettle();
    expect(find.text('x.mp3 · 6.2MB'), findsOneWidget);
    expect(ready(), isFalse);
    await tester.enterText(find.widgetWithText(TextField, '제목'), '새 노래');
    await tester.pump();
    expect(ready(), isTrue);

    service.gate = Completer();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    service.onProgress!(0.456);
    await tester.pump();
    expect(find.text('45%'), findsOneWidget);
    service.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('업로드 성공'), findsOneWidget);
    expect(find.text('새 노래'), findsOneWidget);
  });

  testWidgets('올릴 수 없는 파일은 빨간 글씨로 알린다', (tester) async {
    picked = const UploadFile(path: 'x', name: 'x.txt', size: 1);
    await open(tester);
    await tester.tap(find.byTooltip('음원 추가'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('파일 선택'));
    await tester.pumpAndSettle();
    final error = tester.widget<Text>(find.textContaining('지원하지 않는'));
    expect(error.style!.color, AppColors.error);
  });

  testWidgets('카메라를 열지 못하면 알린다', (tester) async {
    playback.cameraFails = true;
    await open(tester);
    await tester.tap(find.byTooltip('카메라 열기'));
    await tester.pumpAndSettle();
    expect(find.text('카메라를 열지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
  });

  testWidgets('카메라를 쓸 수 없는 휴대폰에는 아이콘이 없다', (tester) async {
    playback.canFilm = false;
    await open(tester);
    expect(find.byTooltip('카메라 열기'), findsNothing);
  });

  testWidgets('뒤로 가면 캘린더로 돌아가고 음원이 끊긴다', (tester) async {
    await open(tester);
    await play(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('캘린더'), findsOneWidget);
    expect(playback.disposed, isTrue);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 740), 2.0),
    (const Size(800, 360), 1.0),
  ]) {
    testWidgets('$size 화면, 글씨 $scale배에서 넘치지 않는다', (tester) async {
      playback.duration = const Duration(hours: 1, minutes: 5);
      await open(tester, size: size, textScale: scale);
      await play(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('음원 추가'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
