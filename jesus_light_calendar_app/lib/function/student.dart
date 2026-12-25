/// 출석부에 나오는 학생
class Student {
  const Student({
    required this.uid,
    required this.email,
    required this.name,
    this.birthYear,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String name;

  /// 태어난 연도를 받기 전에 등록한 학생은 null이다.
  final int? birthYear;

  /// 계정을 발급한 때
  final DateTime? createdAt;

  Student withBirthYear(int year) => Student(
        uid: uid,
        email: email,
        name: name,
        birthYear: year,
        createdAt: createdAt,
      );
}

/// 부서 이름과 나이. 나이는 "올해 - 태어난 연도 + 1"이다.
const departments = [
  (name: '유치부', from: 5, to: 7),
  (name: '유년부', from: 8, to: 10),
  (name: '초등부', from: 11, to: 13),
  (name: '중등부', from: 14, to: 16),
  (name: '고등부', from: 17, to: 19),
];

/// 5세보다 어리거나 19세보다 많으면 부서가 없어 null이다.
String? departmentOf(int? birthYear, int thisYear) {
  if (birthYear == null) return null;
  final age = thisYear - birthYear + 1;
  for (final department in departments) {
    if (age >= department.from && age <= department.to) return department.name;
  }
  return null;
}

/// 휴대폰의 시간대와 상관없이 한국 날짜로 바꾼다.
DateTime koreaDate(DateTime time) {
  final korea = time.toUtc().add(const Duration(hours: 9));
  return DateTime(korea.year, korea.month, korea.day);
}
