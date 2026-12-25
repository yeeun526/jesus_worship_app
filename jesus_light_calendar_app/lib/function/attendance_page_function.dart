import 'dart:async';

import 'package:flutter/foundation.dart';

import 'attendance_service.dart';
import 'student.dart';
import 'student_service.dart';

/// 출석부 화면의 기능
class AttendancePageFunction extends ChangeNotifier {
  AttendancePageFunction({
    AttendanceService? attendance,
    StudentService? students,
    DateTime Function()? now,
  })  : _attendance = attendance ?? AttendanceService(),
        _service = students ?? StudentService(),
        _now = now ?? DateTime.now {
    _month = _firstOfMonth(today);
  }

  final AttendanceService _attendance;
  final StudentService _service;
  final DateTime Function() _now;

  /// 출석을 저장하지 못해 되돌렸을 때 부른다.
  VoidCallback? onSaveFailed;

  /// 보고 있는 부서. "전체"면 null이다. 출석부를 나갔다 와도 그대로다.
  static String? _department;

  @visibleForTesting
  static void resetDepartment() => _department = null;

  late DateTime _month;
  List<Student>? _students;
  Marks? _saved;
  bool _failed = false;
  bool _disposed = false;
  int _loadCount = 0;

  /// 화면에는 바꿨지만 아직 저장하고 있는 칸
  final _saving = <(String, String), Mark?>{};

  DateTime get today => koreaDate(_now());
  DateTime get month => _month;
  String? get department => _department;
  bool get failed => _failed;
  bool get loading => !_failed && (_students == null || _saved == null);
  bool get hasStudents => _students?.isNotEmpty ?? false;

  /// 고른 부서의 학생을 이름순으로
  List<Student> get students => [
        for (final student in _students ?? const <Student>[])
          if (_department == null || departmentName(student) == _department)
            student,
      ];

  List<DateTime> get sundays {
    final first = _month.weekday == DateTime.sunday ? 1 : 8 - _month.weekday;
    final last = DateTime(_month.year, _month.month + 1, 0).day;
    return [
      for (var day = first; day <= last; day += 7)
        DateTime(_month.year, _month.month, day),
    ];
  }

  String? departmentName(Student student) =>
      departmentOf(student.birthYear, today.year);

  // ── 불러오기 ──

  Future<void> load() async {
    final count = ++_loadCount;
    _failed = false;
    _saved = null;
    _notify();
    try {
      final marks = _attendance.loadMonth(_month);
      final students = _students == null ? _service.load() : null;
      final (loadedMarks, loadedStudents) =
          await (marks, students ?? Future<List<Student>?>.value()).wait;
      if (count != _loadCount) return; // 그사이 다른 달로 옮겼다.
      _saved = loadedMarks;
      if (loadedStudents != null) _setStudents(loadedStudents);
    } catch (error) {
      if (count != _loadCount) return;
      debugPrint('출석부 불러오기 실패: $error');
      _failed = true;
    }
    _notify();
  }

  void showMonth(DateTime month) {
    final first = _firstOfMonth(month);
    if (first == _month) return;
    _month = first;
    load();
  }

  void moveMonth(int step) =>
      showMonth(DateTime(_month.year, _month.month + step));

  void showDepartment(String? name) {
    _department = name;
    _notify();
  }

  // ── 출석 ──

  /// 계정을 받은 날부터 센 첫 일요일이 되어야 출석 대상이다.
  bool isTarget(Student student, DateTime sunday) {
    final createdAt = student.createdAt;
    return createdAt == null || !sunday.isBefore(koreaDate(createdAt));
  }

  /// 체크할 수 있는 칸인지. 아니면 "-"로 보여준다.
  bool canMark(Student student, DateTime sunday) =>
      whyNotMark(student, sunday) == null;

  /// "-" 칸을 눌렀을 때 알려 줄 이유. 체크할 수 있는 칸이면 null이다.
  String? whyNotMark(Student student, DateTime sunday) {
    if (sunday.isAfter(today)) return '아직 오지 않은 날짜입니다.';
    if (!isTarget(student, sunday)) return '학생을 추가하기 전 날짜라 체크할 수 없습니다.';
    return null;
  }

  Mark? markOf(Student student, DateTime sunday) {
    final key = (dayKey(sunday), student.uid);
    return _saving.containsKey(key) ? _saving[key] : _saved?[key.$1]?[key.$2];
  }

  /// "8/10". 아직 아무도 체크하지 않았으면 "—/10"이다.
  String countLabel(DateTime sunday) {
    final targets = [
      for (final student in students)
        if (isTarget(student, sunday)) student,
    ];
    final marks = sunday.isAfter(today)
        ? const <Mark>[]
        : [
            for (final student in targets)
              if (markOf(student, sunday) case final mark?) mark,
          ];
    final present = marks.where((mark) => mark == Mark.present).length;
    return '${marks.isEmpty ? '—' : present}/${targets.length}';
  }

  /// 누를 때마다 미체크 → 출석 → 결석 → 미체크
  Future<void> toggle(Student student, DateTime sunday) async {
    if (_saved == null || !canMark(student, sunday)) return;
    final key = (dayKey(sunday), student.uid);
    final alreadySaving = _saving.containsKey(key);
    _saving[key] = switch (markOf(student, sunday)) {
      null => Mark.present,
      Mark.present => Mark.absent,
      Mark.absent => null,
    };
    _notify();
    // 빨리 여러 번 누르면 앞의 저장이 끝난 뒤 마지막 상태만 저장한다.
    if (!alreadySaving) await _save(key, sunday);
  }

  Future<void> _save((String, String) key, DateTime sunday) async {
    try {
      while (true) {
        final mark = _saving[key];
        await _attendance.save(sunday, key.$2, mark);
        _remember(key, mark);
        if (_saving[key] == mark) break;
      }
      _saving.remove(key);
      _notify();
    } catch (error) {
      debugPrint('출석 저장 실패: $error');
      _saving.remove(key); // 마지막으로 저장된 상태로 돌아간다.
      _notify();
      onSaveFailed?.call();
    }
  }

  void _remember((String, String) key, Mark? mark) {
    final day = _saved?.putIfAbsent(key.$1, () => {});
    mark == null ? day?.remove(key.$2) : day?[key.$2] = mark;
  }

  // ── 학생 ──

  /// 부서에 들어갈 수 있는 태어난 연도(5~19세)
  int get firstBirthYear => today.year - departments.last.to + 1;
  int get lastBirthYear => today.year - departments.first.from + 1;

  String? nameError(String name) => name.trim().isEmpty ? '이름을 입력해 주세요.' : null;

  String? emailError(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim())
          ? null
          : '유효한 이메일을 입력해 주세요.';

  String? birthYearError(String text) {
    if (text.trim().isEmpty) return '태어난 연도를 입력해 주세요.';
    final year = int.tryParse(text.trim());
    if (year == null || year < firstBirthYear || year > lastBirthYear) {
      return '$firstBirthYear~$lastBirthYear 사이의 연도를 입력해 주세요.';
    }
    return null;
  }

  /// "2027년에 12세, 초등부". 받을 수 없는 연도면 null이다.
  String? birthYearHint(String text) {
    if (birthYearError(text) != null) return null;
    final birthYear = int.parse(text.trim());
    final year = today.year;
    return '$year년에 ${year - birthYear + 1}세, ${departmentOf(birthYear, year)}';
  }

  /// 계정을 만들고 임시 비밀번호를 돌려준다. 실패하면 null이다.
  /// 이미 있는 이메일이면 [EmailInUseException]이 난다.
  Future<String?> addStudent({
    required String name,
    required String email,
    required String birthYear,
  }) async {
    final student = (
      name: name.trim(),
      email: email.trim().toLowerCase(),
      birthYear: int.parse(birthYear.trim()),
    );
    try {
      final created = await _service.create(
        name: student.name,
        email: student.email,
        birthYear: student.birthYear,
      );
      final added = Student(
        uid: created.uid,
        email: student.email,
        name: student.name,
        birthYear: student.birthYear,
        createdAt: _now(),
      );
      _setStudents([...?_students, added]);
      // 보고 있던 부서가 아니면 새 학생의 부서로 바꿔 보여준다.
      if (_department != null) _department = departmentName(added);
      _notify();
      return created.password;
    } on EmailInUseException {
      unawaited(_refreshStudents());
      rethrow;
    } catch (error) {
      debugPrint('학생 추가 실패: $error');
      unawaited(_refreshStudents());
      return null;
    }
  }

  /// 계정은 만들어졌는데 응답만 받지 못했을 수 있어 명단을 다시 읽는다.
  Future<void> _refreshStudents() async {
    try {
      _setStudents(await _service.load());
      _notify();
    } catch (_) {
      // 지금 보이는 명단을 그대로 둔다.
    }
  }

  /// 새 임시 비밀번호를 돌려준다. 실패하면 null이다.
  Future<String?> reissuePassword(Student student) async {
    try {
      return await _service.reissuePassword(student.uid);
    } catch (error) {
      debugPrint('임시 비밀번호 재발급 실패: $error');
      return null;
    }
  }

  /// 실패하면 false
  Future<bool> changeBirthYear(Student student, String birthYear) async {
    final year = int.parse(birthYear.trim());
    if (year == student.birthYear) return true;
    try {
      await _service.changeBirthYear(student.uid, year);
    } catch (error) {
      debugPrint('태어난 연도 저장 실패: $error');
      return false;
    }
    _setStudents([
      for (final other in _students!)
        other.uid == student.uid ? other.withBirthYear(year) : other,
    ]);
    _notify();
    return true;
  }

  /// 명단, 출석 기록, 로그인 계정을 함께 지운다. 실패하면 false
  Future<bool> deleteStudent(Student student) async {
    try {
      await _service.delete(student.uid);
    } catch (error) {
      debugPrint('학생 삭제 실패: $error');
      return false;
    }
    _setStudents([
      for (final other in _students!)
        if (other.uid != student.uid) other,
    ]);
    _notify();
    return true;
  }

  /// 방금 고친 내용까지 담긴 학생
  Student latest(Student student) => _students!.firstWhere(
        (other) => other.uid == student.uid,
        orElse: () => student,
      );

  void _setStudents(List<Student> students) =>
      _students = students..sort((a, b) => a.name.compareTo(b.name));

  DateTime _firstOfMonth(DateTime day) => DateTime(day.year, day.month);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
