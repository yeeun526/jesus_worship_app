import 'package:flutter/material.dart';

import '../../function/auth_service.dart';

/// 로그인한 사람의 역할을 여러 화면에 알려 준다.
class UserProvider extends ChangeNotifier {
  String? uid, role;

  void setAccount(Account? account) {
    uid = account?.uid;
    role = account?.role;
    notifyListeners();
  }
}
