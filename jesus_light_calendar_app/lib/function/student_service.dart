import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'student.dart';

/// 이미 있는 이메일이라 계정을 만들지 못했다.
class EmailInUseException implements Exception {}

/// 학생 계정에 관해 Firebase와 직접 주고받는 일만 한다.
/// 계정을 만들고 지우는 일은 서버 함수(`functions/index.js`)가 처리한다.
class StudentService {
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  Future<List<Student>> load() async {
    // 휴대폰에 저장된 예전 명단이 아니라 서버의 명단을 읽는다.
    final snapshot = await _users
        .where('role', isEqualTo: 'student')
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return [for (final doc in snapshot.docs) _student(doc.id, doc.data())];
  }

  Student _student(String uid, Map<String, dynamic> data) {
    final email = data['email'] as String? ?? '';
    final name = (data['name'] as String? ?? '').trim();
    return Student(
      uid: uid,
      email: email,
      name: name.isEmpty ? email : name,
      birthYear: (data['birthYear'] as num?)?.toInt(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// 계정을 만들고 uid와 임시 비밀번호를 돌려준다.
  /// 이미 있는 이메일이면 [EmailInUseException]이 난다.
  Future<({String uid, String password})> create({
    required String name,
    required String email,
    required int birthYear,
  }) async {
    try {
      final data = await _call('createStudentAccount', {
        'name': name,
        'email': email,
        'birthYear': birthYear,
      });
      return (
        uid: data['uid'] as String,
        password: data['password'] as String,
      );
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'already-exists') throw EmailInUseException();
      rethrow;
    }
  }

  /// 새 임시 비밀번호를 돌려준다.
  Future<String> reissuePassword(String uid) async {
    final data = await _call('reissueStudentPassword', {'studentUid': uid});
    return data['password'] as String;
  }

  Future<void> changeBirthYear(String uid, int birthYear) =>
      FirebaseFirestore.instance.runTransaction(
        (transaction) async =>
            transaction.update(_users.doc(uid), {'birthYear': birthYear}),
        timeout: const Duration(seconds: 10),
      );

  /// 명단, 출석 기록, 로그인 계정을 함께 지운다.
  Future<void> delete(String uid) async {
    try {
      await _call(
        'deleteStudentRosterAndAttendance',
        {'studentUid': uid},
        timeout: const Duration(minutes: 3),
      );
    } on FirebaseFunctionsException catch (error) {
      // 앞서 지웠는데 응답만 받지 못한 경우다.
      if (error.code != 'not-found') rethrow;
    }
  }

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> data, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name, options: HttpsCallableOptions(timeout: timeout))
        .call<Object?>(data);
    return Map<String, dynamic>.from(result.data! as Map);
  }
}
