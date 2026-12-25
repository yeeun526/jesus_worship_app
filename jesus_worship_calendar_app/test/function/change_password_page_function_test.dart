import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_worship_calendar_app/function/change_password_page_function.dart';

import '../fake_auth_service.dart';

void main() {
  late FakeAuthService auth;
  late ChangePasswordPageFunction function;

  setUp(() {
    auth = FakeAuthService(isSignedIn: true, account: newStudent);
    function = ChangePasswordPageFunction(auth: auth);
  });

  test('AUTH-06 7자는 안 되고 8자부터 된다', () {
    expect(function.check('1234567', '1234567'), PasswordCheck.tooShort);
    expect(function.check('12345678', '12345678'), PasswordCheck.ok);
  });

  test('AUTH-06 짧고 서로 다르면 짧다는 안내가 먼저다', () {
    expect(function.check('1234567', '123'), PasswordCheck.tooShort);
    expect(function.check('12345678', '12345679'), PasswordCheck.notSame);
  });

  test('AUTH-06 바꾼 뒤 새 비밀번호로 이어서 로그인한다', () async {
    expect(
        await function.change('worship2027'), ChangePasswordResult.success);
    expect(auth.changedPasswords, ['worship2027']);
    expect(auth.signIns.single, ('jiwoo@example.com', 'worship2027'));
  });

  test('AUTH-06 바꾸지 못하면 로그인을 유지한 채 실패를 알린다', () async {
    auth.changeError = Exception('internal');
    expect(await function.change('worship2027'), ChangePasswordResult.failed);
    expect(auth.isSignedIn, isTrue);
    expect(auth.signIns, isEmpty);
  });

  test('바꿨지만 이어서 로그인하지 못하면 다시 로그인하게 한다', () async {
    auth.signInError = authError('network-request-failed');
    expect(
        await function.change('worship2027'), ChangePasswordResult.loginAgain);
    expect(auth.isSignedIn, isFalse);
  });
}
