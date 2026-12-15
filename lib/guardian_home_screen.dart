import 'package:chatbot/home_screen.dart';
import 'package:flutter/material.dart';

class GuardianHomeScreen extends StatelessWidget {
  const GuardianHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeScreen(guardianHome: (_) => const GuardianHomeScreen());
  }
}
