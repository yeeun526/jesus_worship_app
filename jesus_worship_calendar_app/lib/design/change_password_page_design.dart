import 'package:flutter/material.dart';

import '../function/change_password_page_function.dart';
import 'widgets/loading_button_design.dart';
import 'widgets/password_field_design.dart';

/// 비밀번호 변경 화면의 모양. 기능은 [ChangePasswordPageFunction]에 있다.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, this.function});

  final ChangePasswordPageFunction? function;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  late final _function = widget.function ?? ChangePasswordPageFunction();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _loading = false;
  PasswordCheck _check = PasswordCheck.ok;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    if (_loading) return;
    final check = _function.check(_password.text, _confirmation.text);
    setState(() => _check = check);
    if (check != PasswordCheck.ok) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final result = await _function.change(_password.text);
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case ChangePasswordResult.success:
        navigator.pushNamedAndRemoveUntil('/calendar', (_) => false);
      case ChangePasswordResult.loginAgain:
        navigator.pushNamedAndRemoveUntil('/login', (_) => false);
        messenger.showSnackBar(const SnackBar(
          content: Text('비밀번호를 바꿨습니다. 새 비밀번호로 로그인해 주세요.'),
        ));
      case ChangePasswordResult.failed:
        setState(() => _loading = false);
        messenger.showSnackBar(const SnackBar(
          content: Text('비밀번호를 바꾸지 못했습니다. 다시 시도해 주세요.'),
        ));
    }
  }

  /// 고치기 시작하면 빨간 표시를 지운다.
  void _clearError(String _) {
    if (_check != PasswordCheck.ok) setState(() => _check = PasswordCheck.ok);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('비밀번호 변경'),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              const Text(
                '교사가 발급한 임시 비밀번호를 안전하게 사용하려면 '
                '계속하기 전에 새 비밀번호를 설정해 주세요.',
              ),
              const SizedBox(height: 20),
              PasswordField(
                controller: _password,
                enabled: !_loading,
                label: '새 비밀번호 (8자 이상)',
                textInputAction: TextInputAction.next,
                errorText: _check == PasswordCheck.tooShort
                    ? '새 비밀번호는 8자 이상 입력해 주세요.'
                    : null,
                onChanged: _clearError,
              ),
              const SizedBox(height: 12),
              PasswordField(
                controller: _confirmation,
                enabled: !_loading,
                label: '새 비밀번호 확인',
                textInputAction: TextInputAction.done,
                errorText: _check == PasswordCheck.notSame
                    ? '비밀번호가 서로 일치하지 않습니다.'
                    : null,
                onChanged: _clearError,
                onSubmitted: (_) => _change(),
              ),
              const SizedBox(height: 28),
              LoadingButton(
                label: '비밀번호 변경 후 계속',
                loading: _loading,
                onPressed: _change,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
