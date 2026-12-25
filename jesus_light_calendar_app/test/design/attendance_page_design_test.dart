import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jesus_light_calendar_app/design/attendance_page_design.dart';
import 'package:jesus_light_calendar_app/design/theme_design.dart';
import 'package:jesus_light_calendar_app/function/attendance_page_function.dart';
import 'package:jesus_light_calendar_app/function/student.dart';

import '../fake_attendance_service.dart';

Student student(String name, {int? birthYear, DateTime? createdAt}) => Student(
      uid: name,
      email: '$name@example.com',
      name: name,
      birthYear: birthYear,
      createdAt: createdAt,
    );

void main() {
  late FakeAttendanceService attendance;
  late FakeStudentService service;

  setUpAll(() => initializeDateFormatting('ko_KR', null));

  setUp(() {
    AttendancePageFunction.resetDepartment();
    attendance = FakeAttendanceService();
    service = FakeStudentService([
      student('강하은', birthYear: 2016),
      student('김도윤', birthYear: 2013),
      student('한지우', createdAt: DateTime.utc(2027, 1, 4, 3)),
    ]);
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        locale: const Locale('ko', 'KR'),
        supportedLocales: const [Locale('ko', 'KR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AttendancePage(
                    function: AttendancePageFunction(
                      attendance: attendance,
                      students: service,
                      now: () => DateTime.utc(2027, 1, 12, 3),
                    ),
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
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder cell(String name, int day) => find.byKey(ValueKey('$name $day'));
  String symbol(WidgetTester tester, String name, int day) => tester
      .widget<Text>(
        find.descendant(of: cell(name, day), matching: find.byType(Text)),
      )
      .data!;

  Future<void> manage(WidgetTester tester, String choice) async {
    await tap(tester, find.byTooltip('학생 관리'));
    await tap(tester, find.text(choice));
  }

  group('출석표', () {
    testWidgets('ATT-02, 03 빈칸에서 ○, ×, 빈칸으로 바뀌고 -는 바뀌지 않는다', (tester) async {
      await open(tester);
      final seen = [symbol(tester, '강하은', 10)];
      for (var i = 0; i < 3; i++) {
        await tap(tester, cell('강하은', 10));
        seen.add(symbol(tester, '강하은', 10));
      }
      expect(seen, ['', '○', '×', '']);
      expect(symbol(tester, '강하은', 17), '-', reason: '미래');
      expect(symbol(tester, '한지우', 3), '-', reason: '계정을 받기 전');
      final saves = attendance.saves.length;
      await tap(tester, cell('강하은', 17));
      await tap(tester, cell('한지우', 3));
      expect(attendance.saves, hasLength(saves));
    });

    testWidgets('ATT-03 -를 누르면 이유를 하나만 알려 준다', (tester) async {
      const future = '아직 오지 않은 날짜입니다.';
      const before = '학생을 추가하기 전 날짜라 체크할 수 없습니다.';
      await open(tester);
      await tap(tester, cell('한지우', 3));
      expect(find.text(before), findsOneWidget);
      await tap(tester, cell('한지우', 17));
      expect(find.text(future), findsOneWidget);
      expect(find.text(before), findsNothing);

      // 빨리 여러 번 눌러도 안내가 쌓이지 않는다.
      for (var i = 0; i < 5; i++) {
        await tester.tap(cell('강하은', 17));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(future), findsNothing);
      expect(attendance.saves, isEmpty);
    });

    testWidgets('ATT-03 저장에 실패하면 되돌리고 안내한다', (tester) async {
      await open(tester);
      attendance.saveFails = true;
      await tap(tester, cell('강하은', 10));
      expect(symbol(tester, '강하은', 10), '');
      expect(find.text('출석을 저장하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
    });

    testWidgets('ATT-03 저장이 끝나기 전에 나가도 실패하면 안내한다', (tester) async {
      await open(tester);
      final gate = attendance.saveGate = Completer<void>();
      attendance.saveFails = true;
      await tap(tester, cell('강하은', 10));
      await tap(tester, find.byType(BackButton));
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('캘린더'), findsOneWidget);
      expect(find.text('출석을 저장하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
    });

    testWidgets('ATT-01 일요일 칸이 화면을 똑같이 나누고 좌우로 넘치지 않는다', (tester) async {
      await open(tester);
      final five = tester.getSize(cell('강하은', 3)).width;
      expect(tester.getSize(cell('강하은', 31)).width, closeTo(five, 0.1));
      expect(tester.getTopRight(cell('강하은', 31)).dx, closeTo(390, 0.1));
      await tap(tester, find.byTooltip('이전 달'));
      expect(find.text('2026.12'), findsOneWidget);
      expect(tester.getSize(cell('강하은', 6)).width, closeTo(five * 5 / 4, 0.1));
      expect(tester.getTopRight(cell('강하은', 27)).dx, closeTo(390, 0.1));
    });

    testWidgets('ATT-01 불러오지 못하면 다시 시도할 수 있다', (tester) async {
      attendance.loadFails = true;
      await open(tester);
      expect(find.text('출석부를 불러오지 못했습니다.'), findsOneWidget);
      attendance.loadFails = false;
      await tap(tester, find.text('다시 시도'));
      expect(cell('강하은', 10), findsOneWidget);
    });

    testWidgets('ATT-09 오늘을 누르면 이번 달로 돌아온다', (tester) async {
      await open(tester);
      await tap(tester, find.byTooltip('다음 달'));
      expect(find.text('2027.02'), findsOneWidget);
      await tap(tester, find.text('오늘'));
      expect(find.text('2027.01'), findsOneWidget);
    });

    testWidgets('ATT-10 부서를 고르면 그 학생만 나온다', (tester) async {
      await open(tester);
      await tap(tester, find.text('초등부'));
      expect(find.text('강하은'), findsOneWidget);
      expect(find.text('김도윤'), findsNothing);
      await tap(tester, find.text('유년부'));
      expect(find.text('이 부서에 학생이 없습니다.'), findsOneWidget);
      await tap(tester, find.text('전체'));
      expect(find.text('김도윤'), findsOneWidget);
    });
  });

  group('AUTH-05 학생 추가', () {
    Future<void> fill(WidgetTester tester, List<String> values) async {
      for (final (index, value) in values.indexed) {
        await tester.enterText(find.byType(TextField).at(index), value);
      }
      await tester.pumpAndSettle();
    }

    testWidgets('틀린 칸 아래에 빨간 글씨로 안내한다', (tester) async {
      await open(tester);
      await manage(tester, '학생 추가');
      await tap(tester, find.text('계정 만들기'));
      expect(find.text('이름을 입력해 주세요.'), findsOneWidget);
      expect(find.text('유효한 이메일을 입력해 주세요.'), findsOneWidget);
      expect(find.text('태어난 연도를 입력해 주세요.'), findsOneWidget);
      await fill(tester, ['한지우', 'jiwoo@', '1916']);
      await tap(tester, find.text('계정 만들기'));
      expect(find.text('이름을 입력해 주세요.'), findsNothing);
      expect(find.text('2009~2023 사이의 연도를 입력해 주세요.'), findsOneWidget);
      expect(service.calls, isEmpty);
    });

    testWidgets('만들면 임시 비밀번호를 보여주고 복사할 수 있다', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await open(tester);
      await manage(tester, '학생 추가');
      await fill(tester, ['최민서', 'Minseo@example.com', '2016']);
      expect(find.text('2027년에 12세, 초등부'), findsOneWidget);
      await tap(tester, find.text('계정 만들기'));
      expect(find.text('학생 계정이 생성됐습니다'), findsOneWidget);
      expect(find.text('이메일: minseo@example.com'), findsOneWidget);
      await tap(tester, find.text('복사하기'));
      expect(copied, 'temporary-password-1');
      expect(find.text('임시 비밀번호를 복사했습니다.'), findsOneWidget);

      // 다시 볼 수 없으므로 바깥을 누르거나 뒤로 가도 닫히지 않는다.
      await tester.tapAt(const Offset(5, 5));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('temporary-password-1'), findsOneWidget);
      await tap(tester, find.text('확인'));
      expect(find.text('temporary-password-1'), findsNothing);
      expect(find.text('최민서'), findsOneWidget);
    });

    testWidgets('AUTH-04 이미 있는 이메일이면 이메일 칸 아래에 안내한다', (tester) async {
      await open(tester);
      service.emailInUse = true;
      await manage(tester, '학생 추가');
      await fill(tester, ['최민서', 'minseo@example.com', '2016']);
      await tap(tester, find.text('계정 만들기'));
      expect(find.text('이미 등록된 이메일입니다.'), findsOneWidget);
      expect(find.text('최민서'), findsOneWidget, reason: '입력한 내용이 남는다');
      await fill(tester, ['최민서', 'minseo2@example.com']);
      expect(find.text('이미 등록된 이메일입니다.'), findsNothing);
    });

    testWidgets('실패하면 안내하고 입력한 내용을 남긴다', (tester) async {
      await open(tester);
      service.fails = true;
      await manage(tester, '학생 추가');
      await fill(tester, ['최민서', 'minseo@example.com', '2016']);
      await tap(tester, find.text('계정 만들기'));
      expect(
        find.text('계정을 만들지 못했습니다. 다시 시도해 주세요.'),
        findsOneWidget,
      );
      expect(find.text('최민서'), findsOneWidget);
    });
  });

  group('학생 정보 창', () {
    testWidgets('AUTH-10 임시 비밀번호를 재발급한다', (tester) async {
      await open(tester);
      await tap(tester, find.text('강하은'));
      expect(find.text('2016년생, 초등부'), findsOneWidget);
      service.fails = true;
      await tap(tester, find.text('임시 비밀번호 재발급'));
      expect(find.text('재발급하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
      service.fails = false;
      await tap(tester, find.text('임시 비밀번호 재발급'));
      expect(find.text('임시 비밀번호를 재발급했습니다'), findsOneWidget);
      expect(find.text('temporary-password-2'), findsOneWidget);
    });

    testWidgets('ATT-11 태어난 연도를 바꾸면 부서가 바로 바뀐다', (tester) async {
      await open(tester);
      await tap(tester, find.text('한지우'));
      expect(find.text('태어난 연도 없음'), findsOneWidget);
      await tap(tester, find.text('변경'));
      service.fails = true;
      await tester.enterText(find.byType(TextField), '2013');
      await tap(tester, find.text('저장'));
      expect(
        find.text('태어난 연도를 저장하지 못했습니다. 다시 시도해 주세요.'),
        findsOneWidget,
      );
      service.fails = false;
      await tap(tester, find.text('저장'));
      expect(find.text('2013년생, 중등부'), findsOneWidget);
    });
  });

  group('ATT-05 학생 삭제', () {
    testWidgets('고르고 확인해야 지워지고, 고르는 동안 출석은 바뀌지 않는다', (tester) async {
      await open(tester);
      await manage(tester, '학생 삭제');
      expect(find.byTooltip('학생 관리'), findsNothing);
      await tap(tester, find.text('선택한 학생 삭제'));
      expect(find.text('학생 삭제'), findsNothing, reason: '고르기 전에는 눌리지 않는다');
      await tap(tester, cell('강하은', 10));
      expect(attendance.saves, isEmpty);
      await tap(tester, cell('강하은', 17));
      expect(find.byType(SnackBar), findsNothing);
      await tap(tester, cell('강하은', 17));
      await tap(tester, find.text('선택한 학생 삭제'));
      expect(find.textContaining('강하은 학생의 명단'), findsOneWidget);
      service.fails = true;
      await tap(tester, find.text('삭제'));
      expect(
        find.text('학생을 삭제하지 못했습니다. 다시 시도해 주세요.'),
        findsOneWidget,
      );
      service.fails = false;
      await tap(tester, find.text('선택한 학생 삭제'));
      await tap(tester, find.text('삭제'));
      expect(find.text('강하은'), findsNothing);
      expect(find.text('학생 명단, 출석 기록, 계정을 삭제했습니다.'), findsOneWidget);
      expect(find.byTooltip('학생 관리'), findsOneWidget);
    });

    testWidgets('뒤로 가면 출석부를 나가지 않고 고르기만 그만둔다', (tester) async {
      await open(tester);
      await manage(tester, '학생 삭제');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('선택한 학생 삭제'), findsNothing);
      expect(find.text('출석 관리'), findsOneWidget);
    });

    testWidgets('ATT-08 학생이 없으면 삭제를 누를 수 없다', (tester) async {
      service.students = [];
      await open(tester);
      expect(find.text('등록된 학생이 없습니다.'), findsOneWidget);
      await manage(tester, '학생 삭제');
      expect(find.text('학생 관리'), findsOneWidget, reason: '창이 그대로다');
    });
  });

  for (final (name, size, scale) in [
    ('작은 휴대폰', const Size(320, 568), 1.0),
    ('글씨를 크게 쓰는 휴대폰', const Size(360, 740), 2.0),
    ('가로 모드', const Size(800, 360), 1.0),
  ]) {
    testWidgets('$name에서 화면이 넘치지 않는다', (tester) async {
      await open(tester, size: size, textScale: scale);
      await tap(tester, find.text('강하은'));
      await tap(tester, find.text('변경'));
      await tap(tester, find.text('취소'));
      await tap(tester, find.text('임시 비밀번호 재발급'));
      await tap(tester, find.text('확인'));
      await manage(tester, '학생 추가');
      await tap(tester, find.text('취소'));
      await manage(tester, '학생 삭제');
      await tap(tester, find.text('김도윤'));
      expect(tester.takeException(), isNull);
    });
  }
}
