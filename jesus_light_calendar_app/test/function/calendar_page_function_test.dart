import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_light_calendar_app/function/calendar_page_function.dart';
import 'package:jesus_light_calendar_app/function/event.dart';
import 'package:jesus_light_calendar_app/function/holidays.dart';
import 'package:jesus_light_calendar_app/function/time_pick_function.dart';

import '../fake_event_service.dart';

void main() {
  final event = Event(id: 'e1', title: '정기 연습', date: DateTime(2027, 1, 9, 14));

  group('일정 저장', () {
    test('CAL-04 바꾼 것이 없으면 저장하지 않는다', () async {
      final events = FakeEventService();
      final ok =
          await CalendarPageFunction(events: events).save(event, before: event);
      expect(ok, isTrue);
      expect(events.writes, isEmpty);
    });

    test('CAL-03, CAL-05 저장이나 삭제에 실패하면 false', () async {
      final events = FakeEventService()..writeFails = true;
      final function = CalendarPageFunction(events: events);
      expect(await function.save(event), isFalse);
      expect(await function.delete(event), isFalse);
    });
  });

  group('일정 불러오기', () {
    late StreamController<({List<Event> events, bool fromCache})> source;
    late List<Object> seen;
    late StreamSubscription<void> subscription;

    setUp(() {
      source = StreamController();
      seen = [];
      subscription = waitForServer(
        source.stream,
        limit: const Duration(milliseconds: 40),
      ).listen(
        (events) => seen.add(events.length),
        onError: (Object error) => seen.add('실패'),
      );
    });
    tearDown(() => subscription.cancel());

    Future<void> pass(int milliseconds) =>
        Future<void>.delayed(Duration(milliseconds: milliseconds));

    test('저장된 일정이 없으면 실패로 보지 않고 서버의 답을 기다린다', () async {
      source.add((events: [], fromCache: true));
      await pass(5);
      expect(seen, isEmpty);
      source.add((events: [], fromCache: false));
      await pass(80);
      expect(seen, [0]);
    });

    test('서버의 답이 오지 않으면 실패를 알리고, 늦게 와도 보여준다', () async {
      source.add((events: [], fromCache: true));
      await pass(80);
      expect(seen, ['실패']);
      source.add((events: [event], fromCache: false));
      await pass(5);
      expect(seen, ['실패', 1]);
    });

    test('저장된 일정이 있으면 바로 보여준다', () async {
      source.add((events: [event], fromCache: true));
      await pass(5);
      expect(seen, [1]);
    });
  });

  test('CAL-02 시간 앞에 오전·오후를 붙인다', () {
    expect(formatTime(DateTime(2027, 1, 1, 0, 5)), '오전 12:05');
    expect(formatTime(DateTime(2027, 1, 1, 12)), '오후 12:00');
    expect(formatTime(DateTime(2027, 1, 1, 16)), '오후 4:00');
  });

  group('CAL-01 공휴일', () {
    /// 한국천문연구원 월력요항과 같은지 본다.
    void sameAs(int year, String expected) {
      final days = [
        for (var day = DateTime(year);
            day.year == year;
            day = DateTime(year, day.month, day.day + 1))
          if (holidayName(day) != null) '${day.month}/${day.day}',
      ];
      expect(days.join(' '), expected);
    }

    test('2027년과 2028년이 월력요항과 같다', () {
      sameAs(
          2027,
          '1/1 2/6 2/7 2/8 2/9 3/1 5/1 5/3 5/5 5/13 6/6 7/17 7/19 8/15 8/16 '
          '9/14 9/15 9/16 10/3 10/4 10/9 10/11 12/25 12/27');
      sameAs(
          2028,
          '1/1 1/26 1/27 1/28 3/1 4/12 5/1 5/2 5/5 6/6 7/17 8/15 '
          '10/2 10/3 10/4 10/5 10/9 12/25');
    });

    test('달력에 나오는 모든 해에 설날과 추석이 있다', () {
      for (var year = 2000; year <= 2100; year++) {
        final names = [
          for (var day = DateTime(year);
              day.year == year;
              day = DateTime(year, day.month, day.day + 1))
            ...?holidayName(day)?.split(', '),
        ];
        expect(names, containsAll(['설날', '추석', '부처님오신날', '성탄절']));
      }
    });

    test('겹친 공휴일은 이름을 함께 보여준다', () {
      expect(holidayName(DateTime(2025, 5, 5)), '어린이날, 부처님오신날');
      expect(holidayName(DateTime(2025, 5, 6)), '대체공휴일');
      expect(holidayName(DateTime(2027, 1, 9)), isNull);
    });
  });

  group('CAL-03 시간 고르기', () {
    TimePickFunction at(int hour, [int minute = 0]) =>
        TimePickFunction(DateTime(2027, 1, 1, hour, minute));

    test('11시와 12시 사이를 넘어가면 오전·오후가 바뀐다', () {
      final time = at(23)..scrollHour(11, 12);
      expect(time.hour24, 0); // 오후 11시 다음은 오전 12시
      time.scrollHour(12, 11);
      expect(time.hour24, 23); // 반대로 돌려도 같다
      expect((at(11)..scrollHour(11, 12)).hour24, 12);
    });

    test('12시 다음은 1시이고 오전·오후는 그대로다', () {
      expect((at(12)..scrollHour(0, 1)).hour24, 13);
    });

    test('59분 다음은 00분이고 시는 그대로다', () {
      final time = at(16, 59)..scrollMinute(60);
      expect((time.hour24, time.minute), (16, 0));
    });

    test('0은 오전 12시, 13~23은 오후로 바꾼다', () {
      expect((at(16)..typeHour('0')).hour24, 0);
      expect((at(9)..typeHour('19')).hour24, 19);
      expect((at(16)..typeHour('5')).hour24, 17);
    });

    test('없는 시간은 안내하고 원래 시간을 둔다', () {
      final time = at(16, 30)
        ..typeHour('24')
        ..typeMinute('75');
      expect(time.hourError, '시는 0~23으로 입력해주세요.');
      expect(time.minuteError, '분은 0~59로 입력해주세요.');
      expect((time.isValid, time.hour24, time.minute), (false, 16, 30));
    });
  });
}
