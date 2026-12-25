import 'package:firebase_auth/firebase_auth.dart';
import 'package:jesus_worship_calendar_app/function/auth_service.dart';

const student =
    Account(uid: 's1', role: 'student', mustChangePassword: false);
const newStudent =
    Account(uid: 's2', role: 'student', mustChangePassword: true);

FirebaseAuthException authError(String code) =>
    FirebaseAuthException(code: code);

/// Firebase 없이 계정을 흉내 낸다.
class FakeAuthService implements AuthService {
  FakeAuthService({this.isSignedIn = false, this.account = student});

  @override
  bool isSignedIn;
  Account? account;

  Object? signInError;
  Object? refreshError;
  Object? loadError;
  Object? changeError;

  final signIns = <(String, String)>[];
  final changedPasswords = <String>[];

  @override
  String? get email => isSignedIn ? 'jiwoo@example.com' : null;

  @override
  Future<void> signIn(String email, String password) async {
    signIns.add((email, password));
    if (signInError != null) throw signInError!;
    isSignedIn = true;
  }

  @override
  Future<void> signOut() async => isSignedIn = false;

  @override
  Future<void> refreshUser() async {
    if (refreshError != null) throw refreshError!;
  }

  @override
  Future<Account?> loadAccount() async {
    if (loadError != null) throw loadError!;
    return account;
  }

  @override
  Future<void> changeTemporaryPassword(String password) async {
    if (changeError != null) throw changeError!;
    changedPasswords.add(password);
  }
}
