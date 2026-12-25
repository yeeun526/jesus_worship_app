import 'package:flutter/material.dart';

/// 와이어프레임(`docs/wireframe/index.html`)에서 쓰는 색
abstract final class AppColors {
  /// 로그인처럼 가장 중요한 버튼의 바탕
  static const button = Color(0xFF444444);

  /// 테두리만 있는 버튼의 선
  static const buttonLine = Color(0xFF777777);

  /// 입력 칸의 밑줄
  static const fieldLine = Color(0xFF888888);

  /// 입력 칸의 이름과 보조 글씨
  static const label = Color(0xFF666666);

  /// 화면 위쪽 제목 아래의 선
  static const divider = Color(0xFFDDDDDD);

  /// 오른쪽 아래 + 버튼
  static const addButton = Color(0xFFD5D5D5);

  /// 아래쪽에 잠깐 뜨는 안내
  static const toast = Color(0xFF333333);

  /// 오류 안내에만 쓰는 빨간색
  static const error = Color(0xFFB3261E);

  /// 달력의 일요일과 공휴일
  static const sunday = Color(0xFFC62828);

  /// 달력의 토요일
  static const saturday = Color(0xFF1A56C4);

  /// 달력에서 일정이 있는 날의 점
  static const eventDot = Color(0xFF5B8DEF);

  /// 출석부 날짜 줄의 바탕
  static const tableHead = Color(0xFFEFEFEF);

  /// 출석부의 결석(×)
  static const absent = Color(0xFF777777);

  /// 출석 대상이 아닌 칸(-)
  static const notTarget = Color(0xFFBBBBBB);

  /// 스크롤로 고를 때 가운데 줄의 바탕
  static const wheelLine = Color(0xFFE4E4E4);
}

/// 앱 전체의 색과 버튼 모양. 포인트 색을 정하면 이 파일만 고치면 된다.
ThemeData appTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: Colors.black,
    dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    primary: Colors.black,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Colors.black,
    onSurfaceVariant: AppColors.label,
    error: AppColors.error,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: Colors.white,
    // 화면 위쪽 제목의 크기
    textTheme: const TextTheme(titleLarge: TextStyle(fontSize: 19)),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: AppColors.divider)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.button,
        foregroundColor: Colors.white,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.black,
        side: const BorderSide(color: AppColors.buttonLine),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.addButton,
      foregroundColor: Colors.black,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.fieldLine, width: 1.5),
      ),
      errorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      width: 296,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.toast,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
  );
}
