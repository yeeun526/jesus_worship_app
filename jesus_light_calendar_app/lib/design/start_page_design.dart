import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/user_provider.dart';
import '../features/calendar/calendar_page.dart';
import '../function/start_page_function.dart';
import 'change_password_page_design.dart';
import 'login_page_design.dart';

/// 앱을 켜면 처음 열리는 화면. 확인하는 동안 로딩을 보여주고, 정해진 화면을 연다.
/// 어느 화면을 열지는 [StartPageFunction]이 정한다.
class StartPage extends StatefulWidget {
  const StartPage({super.key, this.function, this.calendar});

  final StartPageFunction? function;

  /// 테스트에서 캘린더 대신 보여줄 화면
  final Widget? calendar;

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  late final _function = widget.function ?? StartPageFunction();
  StartScreen? _screen;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    try {
      final start = await _function.decide();
      if (!mounted) return;
      context.read<UserProvider>().setAccount(start.account);
      setState(() => _screen = start.screen);
    } catch (error) {
      debugPrint('계정 확인 실패: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _retry() {
    setState(() => _failed = false);
    _decide();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('계정 정보를 확인할 수 없습니다.'),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: _retry, child: const Text('다시 시도')),
            ],
          ),
        ),
      );
    }
    return switch (_screen) {
      null => const Scaffold(body: Center(child: CircularProgressIndicator())),
      StartScreen.login => const LoginPage(),
      StartScreen.changePassword => const ChangePasswordPage(),
      StartScreen.calendar => widget.calendar ?? const CalendarPage(),
    };
  }
}
