import 'dart:async';

import 'package:jesus_light_calendar_app/function/attendance_service.dart';
import 'package:jesus_light_calendar_app/function/student.dart';
import 'package:jesus_light_calendar_app/function/student_service.dart';

/// Firebase 없이 출석 기록을 흉내 낸다.
class FakeAttendanceService implements AttendanceService {
  FakeAttendanceService([this.marks = const {}]);

  Marks marks;
  bool loadFails = false;
  bool saveFails = false;

  /// 있으면 저장이 이것이 끝날 때까지 기다린다.
  Completer<void>? saveGate;
  final loadedMonths = <DateTime>[];
  final saves = <String>[];

  @override
  Future<Marks> loadMonth(DateTime month) async {
    loadedMonths.add(month);
    if (loadFails) throw 'offline';
    return {
      for (final day in marks.entries) day.key: {...day.value},
    };
  }

  @override
  Future<void> save(DateTime day, String uid, Mark? mark) async {
    saves.add('${dayKey(day)} $uid ${mark?.name}');
    await saveGate?.future;
    if (saveFails) throw 'offline';
  }
}

/// Firebase 없이 학생 계정을 흉내 낸다.
class FakeStudentService implements StudentService {
  FakeStudentService([this.students = const []]);

  List<Student> students;
  bool fails = false;
  bool emailInUse = false;
  int loadCount = 0;
  final calls = <String>[];

  @override
  Future<List<Student>> load() async {
    loadCount++;
    return [...students];
  }

  void _call(String what) {
    calls.add(what);
    if (fails) throw 'offline';
  }

  @override
  Future<({String uid, String password})> create({
    required String name,
    required String email,
    required int birthYear,
  }) async {
    _call('추가 $name $email $birthYear');
    if (emailInUse) throw EmailInUseException();
    return (uid: 'new', password: 'temporary-password-1');
  }

  @override
  Future<String> reissuePassword(String uid) async {
    _call('재발급 $uid');
    return 'temporary-password-2';
  }

  @override
  Future<void> changeBirthYear(String uid, int birthYear) async =>
      _call('연도 $uid $birthYear');

  @override
  Future<void> delete(String uid) async => _call('삭제 $uid');
}
