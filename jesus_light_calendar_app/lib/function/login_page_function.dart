import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'auth_service.dart';

enum LoginResult {
  success,

  /// 이메일의 모양이 틀림
  invalidEmail,

  /// 이메일이나 비밀번호가 틀림. 등록되지 않았거나 삭제된 계정도 같다.
  wrongCredentials,

  /// 인터넷이 끊기는 등 그 밖의 이유
  failed,
}

/// 로그인 화면의 기능
class LoginPageFunction {
  LoginPageFunction({AuthService? auth}) : _auth = auth ?? AuthService();

  final AuthService _auth;

  static final _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static const _wrongCredentialCodes = {
    'user-not-found',
    'wrong-password',
    'invalid-credential',
    'user-disabled',
  };

  Future<LoginResult> login(String email, String password) async {
    final address = email.trim();
    if (!_emailShape.hasMatch(address)) return LoginResult.invalidEmail;
    if (password.isEmpty) return LoginResult.wrongCredentials;

    var signedIn = false;
    try {
      await _auth.signIn(address, password);
      signedIn = true;
      if (await _auth.loadAccount() == null) {
        // 명단에서 삭제된 계정이다.
        await _auth.signOut();
        return LoginResult.wrongCredentials;
      }
      return LoginResult.success;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'invalid-email') return LoginResult.invalidEmail;
      if (_wrongCredentialCodes.contains(error.code)) {
        return LoginResult.wrongCredentials;
      }
      debugPrint('로그인 실패: ${error.code}');
    } catch (error) {
      debugPrint('로그인 실패: $error');
    }
    // 실패했다고 안내하면서 로그인은 된 채로 남지 않게 한다.
    if (signedIn) await _auth.signOut();
    return LoginResult.failed;
  }
}
