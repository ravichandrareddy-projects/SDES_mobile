import 'package:flutter/material.dart';
import 'theme/sdes_theme.dart';
import 'screens/splash_screen.dart';

class SDESApp extends StatelessWidget {
  const SDESApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SDOES Companion',
      debugShowCheckedModeBanner: false,
      theme: SDESTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
