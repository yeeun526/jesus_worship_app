import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'firebase_options.dart';

import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'design/attendance_page_design.dart';
import 'design/audio_page_design.dart';
import 'design/login_page_design.dart';
import 'design/start_page_design.dart';
import 'design/theme_design.dart';
import 'features/video/video_page.dart';
import 'function/audio_playback.dart';
import 'function/user_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Intl.defaultLocale = 'ko_KR';
  await initializeDateFormatting('ko_KR', null);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    androidProvider:
        kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
  );

  await AudioPlayback.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => UserProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '예빛',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      locale: const Locale('ko', 'KR'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      home: const StartPage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/calendar': (context) => const StartPage(),
        '/attendance_check': (context) => const AttendancePage(),
        '/audio': (context) => const AudioPage(),
        '/video': (context) => const VideoPage(),
      },
    );
  }
}
