import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_worship_calendar_app/function/start_page_function.dart';

import '../fake_auth_service.dart';

void main() {
  Future<StartScreen> decide(FakeAuthService auth) async =>
      (await StartPageFunction(auth: auth).decide()).screen;

  test('로그인하지 않았으면 로그인 화면', () async {
    expect(await decide(FakeAuthService()), StartScreen.login);
  });

  test('AUTH-06 임시 비밀번호를 바꾸지 않았으면 비밀번호 변경 화면', () async {
    expect(await decide(FakeAuthService(isSignedIn: true, account: newStudent)),
        StartScreen.changePassword);
  });

  test('AUTH-02, 07 로그인이 유지되면 동의를 묻지 않고 바로 캘린더', () async {
    expect(await decide(FakeAuthService(isSignedIn: true)),
        StartScreen.calendar);
  });

  test('AUTH-02 명단에서 삭제됐으면 로그아웃하고 로그인 화면', () async {
    final auth = FakeAuthService(isSignedIn: true, account: null);
    expect(await decide(auth), StartScreen.login);
    expect(auth.isSignedIn, isFalse);
  });

  for (final code in ['user-not-found', 'user-disabled', 'user-token-expired']) {
    test('AUTH-02 로그인 계정이 없어졌으면 로그인 화면: $code', () async {
      final auth = FakeAuthService(isSignedIn: true)
        ..refreshError = authError(code);
      expect(await decide(auth), StartScreen.login);
      expect(auth.isSignedIn, isFalse);
    });
  }

  test('AUTH-02 인터넷이 끊겨도 로그인을 유지한다', () async {
    final auth = FakeAuthService(isSignedIn: true)
      ..refreshError = authError('network-request-failed');
    expect(await decide(auth), StartScreen.calendar);
    expect(auth.isSignedIn, isTrue);
  });
}
