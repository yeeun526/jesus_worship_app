import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_worship_calendar_app/function/login_page_function.dart';

import '../fake_auth_service.dart';

void main() {
  late FakeAuthService auth;
  late LoginPageFunction function;

  setUp(() {
    auth = FakeAuthService();
    function = LoginPageFunction(auth: auth);
  });

  test('AUTH-01 이메일과 비밀번호가 맞으면 로그인한다', () async {
    expect(await function.login(' jiwoo@example.com ', 'pw123456'),
        LoginResult.success);
    expect(auth.signIns.single, ('jiwoo@example.com', 'pw123456'));
    expect(auth.isSignedIn, isTrue);
  });

  for (final email in ['', 'jiwoo', 'jiwoo@', 'jiwoo@example', 'ji woo@a.com']) {
    test('AUTH-01 이메일 형식이 틀리면 서버에 묻지 않는다: "$email"', () async {
      expect(await function.login(email, 'pw123456'), LoginResult.invalidEmail);
      expect(auth.signIns, isEmpty);
    });
  }

  for (final code in [
    'user-not-found',
    'wrong-password',
    'invalid-credential',
    'user-disabled',
  ]) {
    test('AUTH-01 무엇이 틀려도 같은 결과를 준다: $code', () async {
      auth.signInError = authError(code);
      expect(await function.login('a@example.com', 'pw123456'),
          LoginResult.wrongCredentials);
    });
  }

  test('AUTH-01 비밀번호가 비어 있으면 틀린 것으로 본다', () async {
    expect(await function.login('a@example.com', ''),
        LoginResult.wrongCredentials);
    expect(auth.signIns, isEmpty);
  });

  test('AUTH-01 명단에서 삭제된 계정은 로그인되지 않는다', () async {
    auth.account = null;
    expect(await function.login('a@example.com', 'pw123456'),
        LoginResult.wrongCredentials);
    expect(auth.isSignedIn, isFalse);
  });

  test('AUTH-01 인터넷이 끊기면 실패로 안내한다', () async {
    auth.signInError = authError('network-request-failed');
    expect(
        await function.login('a@example.com', 'pw123456'), LoginResult.failed);
  });

  test('로그인한 뒤 계정 정보를 읽지 못하면 로그인을 되돌린다', () async {
    auth.loadError = Exception('unavailable');
    expect(
        await function.login('a@example.com', 'pw123456'), LoginResult.failed);
    expect(auth.isSignedIn, isFalse);
  });
}
