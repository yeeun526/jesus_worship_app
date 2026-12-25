import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jesus_light_calendar_app/core/providers/user_provider.dart';
import 'package:jesus_light_calendar_app/design/calendar_page_design.dart';
import 'package:jesus_light_calendar_app/design/theme_design.dart';
import 'package:jesus_light_calendar_app/design/widgets/month_calendar_design.dart';
import 'package:jesus_light_calendar_app/design/widgets/wheel_design.dart';
import 'package:jesus_light_calendar_app/function/auth_service.dart';
import 'package:jesus_light_calendar_app/function/calendar_page_function.dart';
import 'package:jesus_light_calendar_app/function/event.dart';
import 'package:jesus_light_calendar_app/function/side_menu_function.dart';
import 'package:provider/provider.dart';

import '../fake_auth_service.dart';
import '../fake_event_service.dart';

const teacher = Account(uid: 't1', role: 'admin', mustChangePassword: false);

void main() {
  final now = DateTime.now();
  Event event(int number, {int hour = 14}) => Event(
        id: 'e$number',
        title: '정기 연습 $number',
        date: DateTime(now.year, now.month, now.day, hour),
        createdBy: 't0',
      );

  setUpAll(() => initializeDateFormatting('ko_KR', null));

  Future<void> open(
    WidgetTester tester,
    FakeEventService events, {
    Account account = teacher,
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
        create: (_) => UserProvider()..setAccount(account),
        child: MaterialApp(
          theme: appTheme(),
          locale: const Locale('ko', 'KR'),
          supportedLocales: const [Locale('ko', 'KR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routes: {'/login': (_) => const Text('로그인 화면')},
          home: CalendarPage(
            function: CalendarPageFunction(events: events),
            menu: SideMenuFunction(auth: FakeAuthService(isSignedIn: true)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder count(int n) => find.text('일정 $n개');
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String monthLabel(int year, int month) => '$year년 $month월';

  group('CAL-02 일정 칸', () {
    testWidgets('끌면 손가락을 따라 내려가고 달력이 그만큼 커진다', (tester) async {
      final events = FakeEventService([event(1)]);
      await open(tester, events);
      final top = tester.getTopLeft(count(1)).dy;
      final calendar = tester.getSize(find.byType(MonthCalendar)).height;

      final finger = await tester.startGesture(tester.getCenter(count(1)));
      await finger.moveBy(const Offset(0, 20)); // 끌기로 알아보는 거리
      await tester.pump();
      final start = tester.getTopLeft(count(1)).dy;
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(0, 5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.getTopLeft(count(1)).dy - start, closeTo(100, 1));
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(0, 5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();

      final moved = tester.getTopLeft(count(1)).dy - top;
      expect(moved, greaterThan(180));
      expect(
        tester.getSize(find.byType(MonthCalendar)).height - calendar,
        closeTo(moved, 1),
      );
      expect(count(1).hitTestable(), findsOneWidget);
      expect(find.text('정기 연습 1').hitTestable(), findsNothing);
      expect(events.watchCount, 1, reason: '끄는 동안 다시 불러오지 않는다');

      // 날짜나 일정 칸 위쪽을 눌러도 그대로이고, 끌어올려야 올라온다.
      final low = tester.getTopLeft(count(1)).dy;
      await tap(tester, find.text('${now.day}').first);
      await tap(tester, find.text('오늘'));
      await tap(tester, count(1));
      expect(tester.getTopLeft(count(1)).dy, closeTo(low, 1));
      await tester.timedDrag(
          count(1), const Offset(0, -300), const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(count(1)).dy, closeTo(top, 1));
    });

    testWidgets('목록은 맨 위까지 올린 뒤 더 내리면 칸이 내려간다', (tester) async {
      await open(
          tester, FakeEventService([for (var i = 0; i < 12; i++) event(i)]));
      final top = tester.getTopLeft(count(12)).dy;

      await tester.drag(find.text('정기 연습 1'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('정기 연습 0').hitTestable(), findsNothing);
      expect(tester.getTopLeft(count(12)).dy, top);

      await tester.timedDrag(find.byType(CustomScrollView),
          const Offset(0, 420), const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(count(12)).dy, greaterThan(top + 180));
    });

    testWidgets('교사도 학생처럼 마지막 일정 아래에 빈 곳이 남지 않는다', (tester) async {
      Future<double> gap(Account account) async {
        await open(
            tester, FakeEventService([for (var i = 0; i < 12; i++) event(i)]),
            account: account);
        await tester.drag(find.text('정기 연습 1'), const Offset(0, -2000));
        await tester.pumpAndSettle();
        final last = tester.getRect(find.widgetWithText(ListTile, '정기 연습 11'));
        await tester.pumpWidget(const SizedBox());
        return 800 - 64 - last.bottom;
      }

      expect(await gap(teacher), closeTo(16, 1));
      expect(await gap(student), closeTo(16, 1));
    });
  });

  group('CAL-01 달력', () {
    testWidgets('달만 옮기면 고른 날짜는 그대로이고, 오늘을 누르면 돌아온다', (tester) async {
      await open(tester, FakeEventService([event(1)]));
      await tap(tester, find.byTooltip('다음 달'));
      final next = DateTime(now.year, now.month + 1);
      expect(find.text(monthLabel(next.year, next.month)), findsOneWidget);
      expect(count(1), findsOneWidget);

      await tap(tester, find.text('오늘'));
      expect(find.text(monthLabel(now.year, now.month)), findsOneWidget);
    });

    testWidgets('년/월을 스크롤로 골라 이동하고, 공휴일을 보여준다', (tester) async {
      await open(tester, FakeEventService());
      await tap(tester, find.text(monthLabel(now.year, now.month)));
      final wheels = find.byType(Wheel);
      tester.widget<Wheel>(wheels.first).controller.jumpToItem(2027 - 2000);
      tester.widget<Wheel>(wheels.last).controller.jumpToItem(12 + 1); // 2월
      await tester.pump();
      await tap(tester, find.text('확인'));
      expect(find.text(monthLabel(2027, 2)), findsOneWidget);

      await tap(tester, find.text('9').first);
      expect(find.textContaining('2월 9일 화요일  대체공휴일', findRichText: true),
          findsOneWidget);
      expect(count(0), findsOneWidget);
      Color? color(String day) =>
          tester.widget<Text>(find.text(day).first).style?.color;
      expect(color('8'), AppColors.sunday); // 월요일인 설날 연휴
      expect(color('13'), AppColors.saturday);
      expect(color('10'), Colors.black);
    });

    testWidgets('다른 사람이 바꾼 일정이 바로 보인다', (tester) async {
      final events = FakeEventService();
      await open(tester, events);
      expect(find.text('등록된 일정이 없습니다.'), findsOneWidget);
      final dot = find.byKey(ValueKey('dot-${now.month}-${now.day}'));
      expect(dot, findsNothing);
      events.push([event(1)]);
      await tester.pumpAndSettle();
      expect(find.text('정기 연습 1'), findsOneWidget);
      expect(dot, findsOneWidget);
    });

    testWidgets('불러오지 못하면 안내하고 다시 시도할 수 있다', (tester) async {
      final events = FakeEventService([event(1)])..loadFails = true;
      await open(tester, events);
      expect(find.text('일정을 불러오지 못했습니다.'), findsOneWidget);
      events.loadFails = false;
      await tap(tester, find.text('다시 시도'));
      expect(find.text('정기 연습 1'), findsOneWidget);
    });
  });

  group('CAL-03 일정 추가', () {
    final title = find.widgetWithText(TextField, '일정 제목');

    testWidgets('제목이 비면 칸 아래에 안내하고 저장하지 않는다', (tester) async {
      final events = FakeEventService();
      await open(tester, events);
      await tap(tester, find.byTooltip('일정 추가'));
      await tap(tester, find.text('저장'));
      expect(find.text('일정 제목을 입력해주세요.'), findsOneWidget);
      expect(events.writes, isEmpty);
    });

    testWidgets('실패하면 창과 적은 내용이 남고, 다시 저장할 수 있다', (tester) async {
      final events = FakeEventService()..writeFails = true;
      await open(tester, events);
      await tap(tester, find.byTooltip('일정 추가'));
      await tester.enterText(title, '수련회 준비 모임');
      await tap(tester, find.text('저장'));
      expect(find.text('일정을 저장하지 못했습니다. 다시 시도해 주세요.').hitTestable(),
          findsOneWidget);
      expect(find.text('수련회 준비 모임'), findsOneWidget);

      events.writeFails = false;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.text('저장'));
      expect(title, findsNothing);
      expect(events.lastSaved!.title, '수련회 준비 모임');
      expect(events.lastSaved!.createdBy, 't1');
    });

    testWidgets('취소하거나 창 바깥을 누르면 저장하지 않고 닫힌다', (tester) async {
      final events = FakeEventService();
      await open(tester, events);
      await tap(tester, find.byTooltip('일정 추가'));
      await tester.enterText(title, '수련회');
      await tap(tester, find.text('취소'));
      expect(title, findsNothing);
      await tap(tester, find.byTooltip('일정 추가'));
      await tester.tapAt(const Offset(195, 30));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(events.writes, isEmpty);
    });
  });

  group('CAL-04 일정 수정', () {
    Future<void> openTime(WidgetTester tester) async {
      await tap(tester, find.text('정기 연습 1'));
      await tap(tester, find.text('변경').last);
    }

    testWidgets('시간을 창 안에서 스크롤로 고른다', (tester) async {
      final events = FakeEventService([event(1, hour: 23)]);
      await open(tester, events);
      await openTime(tester);
      expect(find.text('일정 수정'), findsOneWidget);
      await tester.drag(find.byType(Wheel).at(1), const Offset(0, -50));
      await tester.pumpAndSettle();
      expect(find.text('시간: 오전 12:00'), findsOneWidget);
      // 확인을 누르지 않고 저장해도 고른 시간으로 저장한다.
      await tap(tester, find.text('저장'));
      expect(events.lastSaved!.date.hour, 0);
      expect(events.lastSaved!.createdBy, 't0');
    });

    testWidgets('가운데 숫자를 누르면 그 자리에서 입력한다', (tester) async {
      final events = FakeEventService([event(1)]);
      await open(tester, events);
      await openTime(tester);
      await tap(tester, find.byType(Wheel).at(1));
      await tester.enterText(find.byType(TextField).last, '19');
      await tap(tester, find.byType(Wheel).at(2));
      await tester.enterText(find.byType(TextField).last, '75');
      await tap(tester, find.text('저장'));
      expect(find.text('분은 0~59로 입력해주세요.'), findsOneWidget);
      expect(events.writes, isEmpty);

      await tester.enterText(find.byType(TextField).last, '30');
      await tap(tester, find.text('확인'));
      expect(find.text('시간: 오후 7:30'), findsOneWidget);
      expect(find.byType(Wheel), findsNothing);
      await tap(tester, find.text('저장'));
      expect((events.lastSaved!.date.hour, events.lastSaved!.date.minute),
          (19, 30));
    });

    testWidgets('날짜 선택 창에서 고른 날짜로 바뀐다', (tester) async {
      final events = FakeEventService([event(1)]);
      await open(tester, events);
      await tap(tester, find.text('정기 연습 1'));
      await tap(tester, find.text('변경').first);
      expect(find.text('날짜 선택'), findsOneWidget);
      final day = now.day == 15 ? 16 : 15;
      await tap(tester, find.text('$day').last);
      await tap(tester, find.text('확인'));
      await tap(tester, find.text('저장'));
      expect(events.lastSaved!.date, DateTime(now.year, now.month, day, 14));
    });

    testWidgets('학생이 일정을 눌러도 아무 일이 없다', (tester) async {
      await open(tester, FakeEventService([event(1)]), account: student);
      await tap(tester, find.text('정기 연습 1'));
      expect(find.text('일정 수정'), findsNothing);
      expect(find.byTooltip('일정 추가'), findsNothing);
    });
  });

  group('CAL-05 일정 삭제', () {
    Future<void> openDelete(WidgetTester tester) async {
      await tap(tester, find.text('정기 연습 1'));
      await tap(tester, find.text('삭제'));
      expect(find.text('“정기 연습 1” 일정을 삭제하시겠습니까?'), findsOneWidget);
    }

    testWidgets('한 번 더 확인한 뒤 지운다', (tester) async {
      final events = FakeEventService([event(1)]);
      await open(tester, events);
      await openDelete(tester);
      await tap(tester, find.text('취소').last);
      expect(events.writes, isEmpty);
      await tap(tester, find.text('삭제'));
      await tap(tester, find.text('삭제').last);
      expect(events.writes, ['삭제 e1']);
      expect(find.text('일정 수정'), findsNothing);
    });

    testWidgets('실패하면 일정을 그대로 두고 안내한다', (tester) async {
      await open(tester, FakeEventService([event(1)])..writeFails = true);
      await openDelete(tester);
      await tap(tester, find.text('삭제').last);
      expect(find.text('일정을 삭제하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
      expect(find.text('정기 연습 1'), findsOneWidget);
    });
  });

  testWidgets('CAL-07 출석부는 교사에게만 보인다', (tester) async {
    await open(tester, FakeEventService(), account: student);
    expect(find.text('음원'), findsOneWidget);
    expect(find.text('영상'), findsOneWidget);
    expect(find.text('출석부'), findsNothing);
  });

  testWidgets('CAL-07 교사에게는 출석부도 보인다', (tester) async {
    await open(tester, FakeEventService());
    expect(find.text('출석부'), findsOneWidget);
  });

  testWidgets('AUTH-09 옆 메뉴에 이메일과 계정 유형이 나오고 로그아웃한다', (tester) async {
    await open(tester, FakeEventService());
    await tap(tester, find.byTooltip('메뉴'));
    expect(find.text('jiwoo@example.com'), findsOneWidget);
    expect(find.text('교사'), findsOneWidget);
    expect(find.text('개인정보 처리방침'), findsOneWidget);
    await tap(tester, find.text('로그아웃'));
    expect(find.text('로그인 화면'), findsOneWidget);
  });

  group('CAL-09 화면 크기', () {
    testWidgets('가로에서 달력, 일정, 버튼이 모두 보이고 창의 버튼도 보인다', (tester) async {
      await open(tester, FakeEventService([event(1)]),
          size: const Size(740, 340));
      for (final text in ['정기 연습 1', '음원', '영상', '출석부', '28']) {
        expect(find.text(text).first.hitTestable(), findsOneWidget);
      }
      await tap(tester, find.byTooltip('일정 추가'));
      await tap(tester, find.text('변경').last);
      expect(find.text('저장').hitTestable(), findsOneWidget);
      expect(find.text('취소').hitTestable(), findsOneWidget);
    });

    testWidgets('가로로 돌렸다 세워도 고른 날짜와 달이 그대로다', (tester) async {
      await open(tester, FakeEventService());
      await tap(tester, find.byTooltip('다음 달'));
      await tap(tester, find.text('15').first);
      final next = DateTime(now.year, now.month + 1);
      for (final size in const [Size(800, 390), Size(390, 800)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(find.text(monthLabel(next.year, next.month)), findsOneWidget);
        expect(find.textContaining('${next.month}월 15일', findRichText: true),
            findsOneWidget);
      }
    });

    testWidgets('작은 휴대폰에서 글자를 크게 해도 잘리지 않는다', (tester) async {
      await open(tester, FakeEventService([event(1)]),
          size: const Size(320, 568), textScale: 1.6);
      await tester.timedDrag(
          count(1), const Offset(0, 200), const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(count(1).hitTestable(), findsOneWidget);
      await tap(tester, find.byTooltip('일정 추가'));
      await tap(tester, find.text('변경').last);
      expect(find.text('저장').hitTestable(), findsOneWidget);
    });
  });
}
