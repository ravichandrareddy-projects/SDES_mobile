import 'package:flutter/material.dart';
import 'theme/sdes_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/main_navigation.dart';

class SDESApp extends StatelessWidget {
  const SDESApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SDES Companion',
      debugShowCheckedModeBanner: false,
      theme: SDESTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
