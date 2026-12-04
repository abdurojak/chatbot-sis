import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/guardian_home_screen.dart';
import 'package:chatbot/splash_screen.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppThemeController.instance.loadSavedColor();
  runApp(const GuardianApp());
}

class GuardianApp extends StatelessWidget {
  const GuardianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'SIS Mobile Orang Tua',
        debugShowCheckedModeBanner: false,
        theme: AppThemeController.instance.themeData,
        home: SplashScreen(destination: (_) => const GuardianHomeScreen()),
      ),
    );
  }
}
