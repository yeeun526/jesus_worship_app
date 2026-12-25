import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_light_calendar_app/function/attendance_page_function.dart';
import 'package:jesus_light_calendar_app/function/attendance_service.dart';
import 'package:jesus_light_calendar_app/function/student.dart';
import 'package:jesus_light_calendar_app/function/student_service.dart';

import '../fake_attendance_service.dart';

/// 한국 시간으로 2027-01-12(화) 낮 12시
final now = DateTime.utc(2027, 1, 12, 3);
final jan3 = DateTime(2027, 1, 3);
final jan10 = DateTime(2027, 1, 10);
final jan17 = DateTime(2027, 1, 17);

/// 한국 시간의 그날 [hour]시에 발급받은 학생
Student issued(int day, {int hour = 12, int month = 1}) => Student(
      uid: 's',
      email: '',
      name: '한지우',
      createdAt: DateTime.utc(2027, month, day, hour - 9),
    );

Student student(String uid, {int? birthYear}) =>
    Student(uid: uid, email: '', name: uid, birthYear: birthYear);

void main() {
  late FakeAttendanceService attendance;
  late FakeStudentService service;

  setUp(() {
    AttendancePageFunction.resetDepartment();
    attendance = FakeAttendanceService();
    service = FakeStudentService();
  });

  Future<AttendancePageFunction> open([List<Student>? students]) async {
    service.students = students ?? [student('a')];
    final function = AttendancePageFunction(
      attendance: attendance,
      students: service,
      now: () => now,
    );
    await function.load();
    return function;
  }

  group('ATT-01 표', () {
    test('그달의 일요일만 나온다', () async {
      final function = await open();
      expect(function.sundays.map((d) => d.day), [3, 10, 17, 24, 31]);
      function.moveMonth(-1);
      expect(function.month, DateTime(2026, 12));
      expect(function.sundays.map((d) => d.day), [6, 13, 20, 27]);
      function.showMonth(DateTime(2027, 8)); // 1일이 일요일인 달
      expect(function.sundays.map((d) => d.day), [1, 8, 15, 22, 29]);
    });

    test('이름순으로 나온다', () async {
      final function = await open([student('나'), student('다'), student('가')]);
      expect(function.students.map((s) => s.name), ['가', '나', '다']);
    });

    test('달을 빨리 넘기면 마지막에 고른 달만 보여준다', () async {
      final function = await open();
      function
        ..moveMonth(1)
        ..moveMonth(1);
      await pumpEventQueue();
      expect(function.month, DateTime(2027, 3));
      expect(function.loading, isFalse);
      expect(service.loadCount, 1, reason: '달만 옮기면 명단은 다시 읽지 않는다');
    });
  });

  group('ATT-03 상태 변경', () {
    test('누를 때마다 미체크, 출석, 결석, 미체크로 바뀐다', () async {
      final function = await open();
      final a = function.students.single;
      final seen = <Mark?>[];
      for (var i = 0; i < 3; i++) {
        await function.toggle(a, jan10);
        seen.add(function.markOf(a, jan10));
      }
      expect(seen, [Mark.present, Mark.absent, null]);
      expect(attendance.saves, [
        '2027-01-10 a present',
        '2027-01-10 a absent',
        '2027-01-10 a null',
      ]);
    });

    test('미래 날짜는 눌리지 않는다', () async {
      final function = await open();
      await function.toggle(function.students.single, jan17);
      expect(attendance.saves, isEmpty);
    });

    test('저장에 실패하면 되돌리고 알린다', () async {
      attendance.marks = {
        '2027-01-10': {'a': Mark.absent},
      };
      final function = await open();
      var told = 0;
      function.onSaveFailed = () => told++;
      attendance.saveFails = true;
      final a = function.students.single;
      final saving = function.toggle(a, jan10);
      expect(function.markOf(a, jan10), isNull, reason: '화면은 바로 바뀐다');
      await saving;
      expect(function.markOf(a, jan10), Mark.absent);
      expect(told, 1);
    });

    test('저장하는 동안 여러 번 누르면 마지막 상태만 더 저장한다', () async {
      final function = await open();
      final a = function.students.single;
      final gate = attendance.saveGate = Completer<void>();
      final first = function.toggle(a, jan10); // 출석
      function
        ..toggle(a, jan10) // 결석
        ..toggle(a, jan10) // 미체크
        ..toggle(a, jan10) // 출석
        ..toggle(a, jan10); // 결석
      gate.complete();
      await first;
      expect(function.markOf(a, jan10), Mark.absent);
      expect(
        attendance.saves,
        ['2027-01-10 a present', '2027-01-10 a absent'],
      );
    });

    test('저장하는 동안 출석부를 나가도 오류가 나지 않는다', () async {
      final function = await open();
      final gate = attendance.saveGate = Completer<void>();
      attendance.saveFails = true;
      var told = 0;
      function.onSaveFailed = () => told++;
      final saving = function.toggle(function.students.single, jan10);
      function.dispose();
      gate.complete();
      await saving;
      expect(told, 1);
    });
  });

  test('ATT-04 출석 인원', () async {
    final function = await open([for (var i = 0; i < 10; i++) student('s$i')]);
    Marks marks(int present, int absent) => {
          '2027-01-10': {
            for (var i = 0; i < present; i++) 's$i': Mark.present,
            for (var i = 0; i < absent; i++) 's${present + i}': Mark.absent,
          },
        };
    for (final (present, absent, label) in [
      (10, 0, '10/10'),
      (5, 2, '5/10'),
      (0, 10, '0/10'),
      (0, 0, '—/10'),
    ]) {
      attendance.marks = marks(present, absent);
      await function.load();
      expect(function.countLabel(jan10), label);
    }
    expect(function.countLabel(jan17), '—/10', reason: '미래');
  });

  test('ATT-07 계정을 받은 날부터 센 첫 일요일이 되어야 대상이다', () async {
    final function = await open();
    bool target(Student s, DateTime day) => function.isTarget(s, day);
    expect(target(issued(2), jan3), isTrue, reason: '토요일 발급');
    expect(target(issued(3), jan3), isTrue, reason: '일요일 발급');
    expect(target(issued(4), jan3), isFalse, reason: '월요일 발급');
    expect(target(issued(4), jan10), isTrue);
    expect(target(issued(3, hour: 23), jan3), isTrue, reason: '일요일 밤');
    expect(target(issued(4, hour: 1), jan3), isFalse, reason: '월요일 새벽');
    expect(function.countLabel(jan3), '—/1');
  });

  group('ATT-10, 11 부서', () {
    test('나이로 부서를 나눈다', () {
      for (final (from, to, name) in [
        (2021, 2023, '유치부'),
        (2018, 2020, '유년부'),
        (2015, 2017, '초등부'),
        (2012, 2014, '중등부'),
        (2009, 2011, '고등부'),
      ]) {
        for (var year = from; year <= to; year++) {
          expect(departmentOf(year, 2027), name, reason: '$year');
        }
      }
      expect(departmentOf(2008, 2027), isNull, reason: '20세');
      expect(departmentOf(2024, 2027), isNull, reason: '4세');
      expect(departmentOf(null, 2027), isNull);
      expect(departmentOf(2014, 2028), '중등부', reason: '해가 바뀐 뒤');
    });

    test('고른 부서의 학생만 보이고 인원도 그 부서만 센다', () async {
      attendance.marks = {
        '2027-01-10': {'초': Mark.present, '중': Mark.present},
      };
      final function = await open([
        student('초', birthYear: 2016),
        student('중', birthYear: 2013),
        student('모름'),
      ]);
      expect(function.countLabel(jan10), '2/3');
      function.showDepartment('초등부');
      expect(function.students.map((s) => s.uid), ['초']);
      expect(function.countLabel(jan10), '1/1');
    });

    test('달을 옮기거나 출석부를 다시 열어도 고른 부서가 그대로다', () async {
      final function = await open();
      function
        ..showDepartment('중등부')
        ..moveMonth(-1);
      expect(function.department, '중등부');
      expect((await open()).department, '중등부');
    });

    test('해는 한국 시간으로 바뀐다', () async {
      final function = AttendancePageFunction(
        attendance: attendance,
        students: service,
        now: () => DateTime.utc(2026, 12, 31, 15), // 한국은 2027-01-01
      );
      expect(function.today, DateTime(2027));
    });

    test('태어난 연도를 확인한다', () async {
      final function = await open();
      expect(function.birthYearError(''), '태어난 연도를 입력해 주세요.');
      for (final wrong in ['2008', '2024', '201', '1916']) {
        expect(
          function.birthYearError(wrong),
          '2009~2023 사이의 연도를 입력해 주세요.',
        );
      }
      expect(function.birthYearError('2009'), isNull);
      expect(function.birthYearError('2023'), isNull);
      expect(function.birthYearHint('2016'), '2027년에 12세, 초등부');
      expect(function.birthYearHint('201'), isNull);
    });
  });

  group('AUTH-04, 05 학생 추가', () {
    Future<String?> add(AttendancePageFunction function) => function.addStudent(
          name: ' 한지우 ',
          email: ' Jiwoo@Example.com ',
          birthYear: '2016',
        );

    test('이름과 이메일을 다듬어 만들고 바로 명단에 넣는다', () async {
      final function = await open([student('강하은')]);
      expect(await add(function), 'temporary-password-1');
      expect(service.calls, ['추가 한지우 jiwoo@example.com 2016']);
      expect(function.students.map((s) => s.name), ['강하은', '한지우']);
    });

    test('다른 부서를 보고 있으면 새 학생의 부서로 바꾼다', () async {
      final function = await open();
      await add(function);
      expect(function.department, isNull, reason: '전체는 그대로');
      function.showDepartment('고등부');
      await add(function);
      expect(function.department, '초등부');
    });

    test('이미 있는 이메일과 그 밖의 실패를 나눠 알린다', () async {
      final function = await open();
      service.fails = true;
      expect(await add(function), isNull);
      service
        ..fails = false
        ..emailInUse = true;
      await expectLater(add(function), throwsA(isA<EmailInUseException>()));
      expect(function.students, hasLength(1));
    });

    test('계정은 만들어졌는데 응답만 못 받았으면 명단에 나온다', () async {
      final function = await open();
      service
        ..fails = true
        ..students = [student('a'), student('한지우')];
      await add(function);
      await pumpEventQueue();
      expect(function.students, hasLength(2));
    });

    test('이메일 형식을 확인한다', () async {
      final function = await open();
      for (final wrong in ['', 'jiwoo', 'jiwoo@', 'jiwoo@a', 'a b@c.com']) {
        expect(function.emailError(wrong), '유효한 이메일을 입력해 주세요.');
      }
      expect(function.emailError(' jiwoo@example.com '), isNull);
      expect(function.nameError('  '), '이름을 입력해 주세요.');
    });
  });

  test('ATT-05 학생을 지우면 명단에서 빠지고, 실패하면 남는다', () async {
    final function = await open([student('a'), student('b')]);
    service.fails = true;
    expect(await function.deleteStudent(function.students.first), isFalse);
    expect(function.students, hasLength(2));
    service.fails = false;
    expect(await function.deleteStudent(function.students.first), isTrue);
    expect(function.students.map((s) => s.uid), ['b']);
  });

  test('예전 앱이 남긴 지각과 attendees는 출석으로 읽는다', () {
    expect(
      parseMarks({
        'status': {'a': 'present', 'b': 'absent', 'c': 'late', 'd': ''},
        'attendees': {'e': true, 'f': false, 'b': true},
      }),
      {
        'a': Mark.present,
        'b': Mark.absent,
        'c': Mark.present,
        'e': Mark.present,
      },
    );
  });
}
