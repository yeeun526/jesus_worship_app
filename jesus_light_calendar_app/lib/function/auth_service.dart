import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// 로그인한 사람의 계정 정보
class Account {
  const Account({
    required this.uid,
    required this.role,
    required this.mustChangePassword,
  });

  final String uid;

  /// 교사는 `admin`, 학생은 `student`
  final String role;

  /// 교사가 발급한 임시 비밀번호를 아직 바꾸지 않았는지
  final bool mustChangePassword;
}

/// 로그인과 계정에 관해 Firebase와 직접 주고받는 일만 한다.
/// 화면별 판단은 각 `*_page_function.dart`에서 한다.
class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  bool get isSignedIn => _auth.currentUser != null;

  String? get email => _auth.currentUser?.email;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  /// 서버에 계정이 아직 있는지 다시 확인한다. 없으면 [FirebaseAuthException]이 난다.
  Future<void> refreshUser() async => _auth.currentUser?.reload();

  /// 로그인한 사람의 계정 정보. 계정이 삭제됐으면 null이다.
  Future<Account?> loadAccount() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = doc.data();
    if (data == null) {
      // 인터넷이 끊겨 휴대폰에 저장된 자료로 답한 것이면 삭제됐다고 볼 수 없다.
      if (doc.metadata.isFromCache) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
      }
      return null;
    }
    return Account(
      uid: uid,
      role: data['role'] as String? ?? 'member',
      mustChangePassword: data['requirePasswordChange'] == true,
    );
  }

  /// 임시 비밀번호를 새 비밀번호로 바꾼다. 서버 함수가 처리한다.
  Future<void> changeTemporaryPassword(String password) async {
    await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('completeStudentPasswordChange')
        .call({'password': password});
  }
}
