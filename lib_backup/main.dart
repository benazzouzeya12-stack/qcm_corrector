import 'theme.dart';
import 'package:flutter/material.dart';
import 'screens/exams_screen.dart';

void main() {
  runApp(const QcmApp());
}

class QcmApp extends StatelessWidget {
  const QcmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QCM Corrector',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const ExamsScreen(),
    );
  }
}