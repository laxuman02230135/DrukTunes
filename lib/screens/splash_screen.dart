import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'onboarding_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';  // Add flutter_animate to pubspec.yaml
import 'home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();

    Timer(Duration(seconds: 3), () {
      final user = Supabase.instance.client.auth.currentUser;
      final next = (user != null) ? const HomeScreen() : const OnboardingScreen();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => next,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.maroon, AppColors.gold],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Replace with DrukTunes dragon/music symbol logo widget
            Icon(Icons.music_note, color: Colors.white, size: 96).animate().fadeIn(duration: 1200.ms),
            SizedBox(height: 20),
            Text(
              "Experience the rhythm of Bhutan.",
              style: TextStyle(
                fontSize: 20,
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ).animate().fadeIn(delay: 800.ms, duration: 1400.ms),
          ],
        ),
      ),
    );
  }
}
