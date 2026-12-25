import 'package:flutter/foundation.dart';

import 'auth_service.dart';

enum PasswordCheck { ok, tooShort, notSame }

enum ChangePasswordResult {
  success,

  /// 비밀번호는 바뀌었지만 다시 로그인해야 함
  loginAgain,

  failed,
}

/// 비밀번호 변경 화면의 기능
class ChangePasswordPageFunction {
  ChangePasswordPageFunction({AuthService? auth})
      : _auth = auth ?? AuthService();

  final AuthService _auth;

  static const minLength = 8;

  /// 짧은 것을 먼저 알려 준다. 두 칸이 달라도 짧으면 [PasswordCheck.tooShort]다.
  PasswordCheck check(String password, String confirmation) {
    if (password.length < minLength) return PasswordCheck.tooShort;
    if (password != confirmation) return PasswordCheck.notSame;
    return PasswordCheck.ok;
  }

  Future<ChangePasswordResult> change(String password) async {
    final email = _auth.email;
    try {
      await _auth.changeTemporaryPassword(password);
    } catch (error) {
      debugPrint('비밀번호 변경 실패: $error');
      return ChangePasswordResult.failed;
    }

    // 서버에서 비밀번호를 바꾸면 예전 로그인이 끊긴다. 새 비밀번호로 이어서 로그인한다.
    try {
      if (email == null) throw StateError('이메일이 없습니다.');
      await _auth.signIn(email, password);
      return ChangePasswordResult.success;
    } catch (error) {
      debugPrint('비밀번호 변경 뒤 로그인 실패: $error');
      await _auth.signOut();
      return ChangePasswordResult.loginAgain;
    }
  }
}
