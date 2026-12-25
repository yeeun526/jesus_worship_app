import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/user_provider.dart';
import '../function/account_page_function.dart';

/// 계정 관리 화면의 모양. 기능은 [AccountPageFunction]에 있다.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key, this.function});

  final AccountPageFunction? function;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final _function = widget.function ?? AccountPageFunction();

  Future<void> _logout() async {
    await _function.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _openPrivacyPolicy() async {
    if (await _function.openPrivacyPolicy() || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('개인정보 처리방침을 열 수 없습니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<UserProvider>().role;

    return Scaffold(
      appBar: AppBar(title: const Text('계정 관리')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('이메일'),
            subtitle: Text(_function.email ?? '로그인 정보 없음'),
          ),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('계정 유형'),
            subtitle: Text(role == 'admin' ? '교사' : '학생'),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('개인정보 처리방침'),
            onTap: _openPrivacyPolicy,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('로그아웃'),
            onTap: _logout,
          ),
        ],
      ),
    );
  }
}
