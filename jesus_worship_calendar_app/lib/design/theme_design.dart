import 'package:flutter/material.dart';

/// 앱 전체의 색과 버튼 모양. 와이어프레임처럼 흰 바탕에 검은 선이다.
/// 포인트 색을 정하면 이 파일만 고치면 된다.
ThemeData appTheme() {
  const line = BorderSide(color: Colors.black);
  final colors = ColorScheme.fromSeed(
    seedColor: Colors.black,
    dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    primary: Colors.black,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Colors.black,
    // 오류 안내에만 쓰는 빨간색
    error: const Color(0xFFB3261E),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        disabledBackgroundColor: Colors.white,
        side: line,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.black,
        side: line,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      shape: RoundedRectangleBorder(
        side: line,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
  );
}
