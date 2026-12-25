import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jesus_worship_calendar_app/core/providers/user_provider.dart';
import 'package:jesus_worship_calendar_app/design/change_password_page_design.dart';
import 'package:jesus_worship_calendar_app/design/login_page_design.dart';
import 'package:jesus_worship_calendar_app/design/start_page_design.dart';
import 'package:jesus_worship_calendar_app/function/change_password_page_function.dart';
import 'package:jesus_worship_calendar_app/function/login_page_function.dart';
import 'package:jesus_worship_calendar_app/function/start_page_function.dart';
import 'package:provider/provider.dart';

import '../fake_auth_service.dart';

void main() {
  late FakeAuthService auth;
  setUp(() => auth = FakeAuthService());

  Future<void> open(WidgetTester tester, Widget page) => tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => UserProvider(),
          child: MaterialApp(home: page, routes: {
            '/calendar': (_) => const Text('캘린더 화면'),
            '/login': (_) => const Scaffold(body: Text('로그인 화면')),
          }),
        ),
      );

  TextField field(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(TextField, label));

  group('로그인 화면', () {
    Future<void> login(WidgetTester tester, String email, String pw) async {
      await open(tester, LoginPage(function: LoginPageFunction(auth: auth)));
      await tester.enterText(find.widgetWithText(TextField, '이메일'), email);
      await tester.enterText(find.widgetWithText(TextField, '비밀번호'), pw);
      await tester.tap(find.widgetWithText(FilledButton, '로그인'));
      await tester.pumpAndSettle();
    }

    testWidgets('AUTH-03, 10 회원가입 버튼이 없고 분실 안내가 있다', (tester) async {
      await open(tester, LoginPage(function: LoginPageFunction(auth: auth)));
      expect(find.textContaining('회원가입'), findsNothing);
      expect(find.text('비밀번호를 잊었다면 교사에게 문의하세요.'), findsOneWidget);
    });

    testWidgets('AUTH-01 맞으면 캘린더로 간다', (tester) async {
      await login(tester, 'jiwoo@example.com', 'pw123456');
      expect(find.text('캘린더 화면'), findsOneWidget);
    });

    testWidgets('AUTH-01 틀리면 두 칸이 빨갛고, 고치면 사라진다', (tester) async {
      auth.signInError = authError('invalid-credential');
      await login(tester, 'jiwoo@example.com', 'wrongpass');
      final red = Theme.of(tester.element(find.byType(LoginPage)))
          .colorScheme
          .error;
      expect(
          field(tester, '이메일').decoration!.enabledBorder!.borderSide.color, red);
      expect(field(tester, '비밀번호').decoration!.errorText,
          '이메일 혹은 비밀번호가 틀렸습니다.');
      expect(find.byType(SnackBar), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, '비밀번호'), 'again');
      await tester.pumpAndSettle();
      expect(find.text('이메일 혹은 비밀번호가 틀렸습니다.'), findsNothing);
      expect(field(tester, '이메일').decoration!.enabledBorder, isNull);
    });

    testWidgets('AUTH-01 이메일 형식이 틀리면 이메일 칸 아래에 안내한다', (tester) async {
      await login(tester, 'jiwoo', 'pw123456');
      expect(field(tester, '이메일').decoration!.errorText, '유효하지 않은 이메일 형식입니다.');
      expect(field(tester, '비밀번호').decoration!.errorText, isNull);
    });

    testWidgets('AUTH-01 인터넷이 끊기면 토스트가 뜨고 적은 내용은 남는다', (tester) async {
      auth.signInError = authError('network-request-failed');
      await login(tester, 'jiwoo@example.com', 'pw123456');
      expect(
          find.widgetWithText(SnackBar, '일시적인 오류가 발생했습니다. 다시 시도해주세요.'),
          findsOneWidget);
      expect(field(tester, '이메일').controller!.text, 'jiwoo@example.com');
      expect(field(tester, '비밀번호').controller!.text, 'pw123456');
    });

    testWidgets('AUTH-13 눈 아이콘은 지금 상태를 나타낸다', (tester) async {
      await open(tester, LoginPage(function: LoginPageFunction(auth: auth)));
      expect(field(tester, '비밀번호').obscureText, isTrue);
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      expect(field(tester, '비밀번호').obscureText, isFalse);
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      expect(field(tester, '비밀번호').obscureText, isTrue);
    });
  });

  group('비밀번호 변경 화면', () {
    const first = '새 비밀번호 (8자 이상)', second = '새 비밀번호 확인';

    Future<void> change(WidgetTester tester, String a, String b) async {
      auth
        ..isSignedIn = true
        ..account = newStudent;
      await open(
          tester,
          ChangePasswordPage(
              function: ChangePasswordPageFunction(auth: auth)));
      await tester.enterText(find.widgetWithText(TextField, first), a);
      await tester.enterText(find.widgetWithText(TextField, second), b);
      await tester.tap(find.text('비밀번호 변경 후 계속'));
      await tester.pumpAndSettle();
    }

    testWidgets('AUTH-06 짧으면 새 비밀번호 칸만 빨갛다', (tester) async {
      await change(tester, 'hi2027', 'hi2027');
      expect(
          field(tester, first).decoration!.errorText, '새 비밀번호는 8자 이상 입력해 주세요.');
      expect(field(tester, second).decoration!.errorText, isNull);
      expect(auth.changedPasswords, isEmpty);
    });

    testWidgets('AUTH-06 서로 다르면 확인 칸만 빨갛다', (tester) async {
      await change(tester, 'worship2027', 'worship207');
      expect(field(tester, first).decoration!.errorText, isNull);
      expect(
          field(tester, second).decoration!.errorText, '비밀번호가 서로 일치하지 않습니다.');
    });

    testWidgets('AUTH-06 바꾸면 캘린더로 간다', (tester) async {
      await change(tester, 'worship2027', 'worship2027');
      expect(find.text('캘린더 화면'), findsOneWidget);
    });

    testWidgets('AUTH-06 실패하면 토스트가 뜨고 화면이 남는다', (tester) async {
      auth.changeError = Exception('internal');
      await change(tester, 'worship2027', 'worship2027');
      expect(find.widgetWithText(SnackBar, '비밀번호를 바꾸지 못했습니다. 다시 시도해 주세요.'),
          findsOneWidget);
      expect(find.byType(ChangePasswordPage), findsOneWidget);
    });

    testWidgets('이어서 로그인하지 못하면 로그인 화면에서 안내한다', (tester) async {
      auth.signInError = authError('network-request-failed');
      await change(tester, 'worship2027', 'worship2027');
      expect(find.text('로그인 화면'), findsOneWidget);
      expect(find.text('비밀번호를 바꿨습니다. 새 비밀번호로 로그인해 주세요.'), findsOneWidget);
    });

    testWidgets('AUTH-06, 13 뒤로 갈 수 없고 눈 아이콘은 칸마다 따로 움직인다', (tester) async {
      await change(tester, '', '');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(ChangePasswordPage), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off).first);
      await tester.pump();
      expect(field(tester, first).obscureText, isFalse);
      expect(field(tester, second).obscureText, isTrue);
    });
  });

  group('시작 화면', () {
    Future<void> start(WidgetTester tester) async {
      await open(
          tester,
          StartPage(
            function: StartPageFunction(auth: auth),
            calendar: Builder(
                builder: (c) =>
                    Text('역할 ${c.watch<UserProvider>().role}')),
          ));
      await tester.pumpAndSettle();
    }

    testWidgets('캘린더를 열 때 역할을 알려 준다', (tester) async {
      auth.isSignedIn = true;
      await start(tester);
      expect(find.text('역할 student'), findsOneWidget);
    });

    testWidgets('계정을 읽지 못하면 다시 시도할 수 있다', (tester) async {
      auth
        ..isSignedIn = true
        ..loadError = Exception('unavailable');
      await start(tester);
      expect(find.text('계정 정보를 확인할 수 없습니다.'), findsOneWidget);
      auth.loadError = null;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('역할 student'), findsOneWidget);
    });
  });
}
