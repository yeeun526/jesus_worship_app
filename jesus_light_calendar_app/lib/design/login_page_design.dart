import 'package:flutter/material.dart';

import '../function/login_page_function.dart';
import 'widgets/loading_button_design.dart';
import 'widgets/password_field_design.dart';

/// 로그인 화면의 모양. 기능은 [LoginPageFunction]에 있다.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.function});

  final LoginPageFunction? function;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final _function = widget.function ?? LoginPageFunction();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  LoginResult? _result;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _result = null;
    });

    final result = await _function.login(_email.text, _password.text);
    if (!mounted) return;
    if (result == LoginResult.success) {
      Navigator.of(context).pushNamedAndRemoveUntil('/calendar', (_) => false);
      return;
    }
    setState(() {
      _loading = false;
      _result = result;
    });
    if (result == LoginResult.failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('일시적인 오류가 발생했습니다. 다시 시도해주세요.')),
      );
    }
  }

  /// 고치기 시작하면 빨간 표시를 지운다.
  void _clearError(String _) {
    if (_result != null) setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wrong = _result == LoginResult.wrongCredentials;
    final redLine = UnderlineInputBorder(
      borderSide: BorderSide(color: colors.error, width: 1.5),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('로그인'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            TextField(
              controller: _email,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              onChanged: _clearError,
              decoration: InputDecoration(
                labelText: '이메일',
                errorText: _result == LoginResult.invalidEmail
                    ? '유효하지 않은 이메일 형식입니다.'
                    : null,
                // 문구는 비밀번호 칸 아래에 한 번만 나오고, 줄은 두 칸 모두 빨갛다.
                enabledBorder: wrong ? redLine : null,
                focusedBorder: wrong ? redLine : null,
                labelStyle: wrong ? TextStyle(color: colors.error) : null,
              ),
            ),
            const SizedBox(height: 12),
            PasswordField(
              controller: _password,
              enabled: !_loading,
              label: '비밀번호',
              textInputAction: TextInputAction.done,
              errorText: wrong ? '이메일 혹은 비밀번호가 틀렸습니다.' : null,
              onChanged: _clearError,
              onSubmitted: (_) => _login(),
            ),
            const SizedBox(height: 28),
            LoadingButton(label: '로그인', loading: _loading, onPressed: _login),
            const SizedBox(height: 20),
            Text(
              '비밀번호를 잊었다면 교사에게 문의하세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
