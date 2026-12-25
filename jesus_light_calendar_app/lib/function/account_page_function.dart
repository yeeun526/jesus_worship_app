import 'package:url_launcher/url_launcher.dart';

import 'auth_service.dart';

/// 계정 관리 화면의 기능
class AccountPageFunction {
  AccountPageFunction({AuthService? auth}) : _auth = auth ?? AuthService();

  final AuthService _auth;

  static final _privacyPolicy = Uri.parse(
    'https://github.com/yeeun526/jesus_worship_app/blob/main/privacy-policy.html',
  );

  String? get email => _auth.email;

  Future<void> logout() => _auth.signOut();

  /// 열지 못하면 false
  Future<bool> openPrivacyPolicy() async {
    try {
      return await launchUrl(
        _privacyPolicy,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
