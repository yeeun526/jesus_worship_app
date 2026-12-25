import 'package:cloud_firestore/cloud_firestore.dart';

/// 한 칸의 출석. 체크하지 않은 칸은 null이다.
enum Mark { present, absent }

/// 날짜("2027-01-10")마다 학생 uid와 출석
typedef Marks = Map<String, Map<String, Mark>>;

String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);

/// 출석 기록에 관해 Firebase와 직접 주고받는 일만 한다.
class AttendanceService {
  CollectionReference<Map<String, dynamic>> _days(DateTime month) =>
      FirebaseFirestore.instance
          .collection('attendance')
          .doc(dayKey(month).substring(0, 7))
          .collection('days');

  Future<Marks> loadMonth(DateTime month) async {
    final snapshot = await _days(month)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return {
      for (final doc in snapshot.docs) doc.id: parseMarks(doc.data()),
    };
  }

  /// [mark]가 null이면 체크를 지운다. 서버에 저장돼야 끝난다.
  Future<void> save(DateTime day, String uid, Mark? mark) =>
      FirebaseFirestore.instance.runTransaction(
        (transaction) async => transaction.set(
          _days(day).doc(dayKey(day)),
          {
            'status': {uid: mark?.name ?? FieldValue.delete()},
            // 예전 앱이 쓰던 자리. 남겨 두면 지운 체크가 다시 나타난다.
            'attendees': {uid: FieldValue.delete()},
          },
          SetOptions(merge: true),
        ),
        timeout: const Duration(seconds: 10),
      );
}

/// 하루치 문서를 읽는다. 예전 앱이 남긴 지각(late)과 attendees는 출석으로 본다.
Map<String, Mark> parseMarks(Map<String, dynamic> data) {
  final status = data['status'] as Map<String, dynamic>? ?? const {};
  final attendees = data['attendees'] as Map<String, dynamic>? ?? const {};
  return {
    for (final entry in attendees.entries)
      if (entry.value == true) entry.key: Mark.present,
    for (final entry in status.entries)
      if (entry.value == 'present' || entry.value == 'late')
        entry.key: Mark.present
      else if (entry.value == 'absent')
        entry.key: Mark.absent,
  };
}
