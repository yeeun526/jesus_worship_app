import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';

enum StartScreen { login, changePassword, calendar }

/// 앱을 켜거나 로그인한 뒤 어느 화면을 열지 정한다.
class StartPageFunction {
  StartPageFunction({AuthService? auth}) : _auth = auth ?? AuthService();

  final AuthService _auth;

  /// 서버에서 계정이 없어졌거나 로그인이 끊긴 경우
  static const _signedOutCodes = {
    'user-not-found',
    'user-disabled',
    'user-token-expired',
    'invalid-user-token',
  };

  Future<({StartScreen screen, Account? account})> decide() async {
    if (!_auth.isSignedIn) return _login;

    try {
      await _auth.refreshUser();
    } on FirebaseAuthException catch (error) {
      if (_signedOutCodes.contains(error.code)) return _signOut();
      // 인터넷이 끊긴 것이면 로그인을 유지하고 계속한다.
    }

    final account = await _auth.loadAccount();
    if (account == null) return _signOut();
    return (
      screen: account.mustChangePassword
          ? StartScreen.changePassword
          : StartScreen.calendar,
      account: account,
    );
  }

  static const _login = (screen: StartScreen.login, account: null);

  Future<({StartScreen screen, Account? account})> _signOut() async {
    await _auth.signOut();
    return _login;
  }
}
