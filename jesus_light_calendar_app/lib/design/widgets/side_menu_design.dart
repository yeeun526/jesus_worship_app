import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/providers/user_provider.dart';
import '../../function/side_menu_function.dart';

/// 햄버거 버튼을 누르면 왼쪽에서 나오는 메뉴. 기능은 [SideMenuFunction]에 있다.
/// 알림 설정(CAL-08)은 알림 기능을 만들 때 여기에 넣는다.
class SideMenu extends StatelessWidget {
  const SideMenu({super.key, required this.function});

  final SideMenuFunction function;

  Future<void> _logout(BuildContext context) async {
    final navigator = Navigator.of(context);
    await function.logout();
    navigator.pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    if (await function.openPrivacyPolicy()) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('개인정보 처리방침을 열 수 없습니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.watch<UserProvider>().role == 'admin';
    final email = function.email;

    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(18)),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('예빛', style: TextStyle(fontSize: 21)),
                  const SizedBox(height: 12),
                  if (email != null)
                    Text(email, style: const TextStyle(fontSize: 15)),
                  Text(
                    isTeacher ? '교사' : '학생',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('개인정보 처리방침'),
              onTap: () => _openPrivacyPolicy(context),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('로그아웃'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}
