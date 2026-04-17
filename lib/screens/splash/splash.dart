import 'dart:async';
import 'package:auto_reply_wa/app_theme/app_theme.dart';
import 'package:auto_reply_wa/screens/home_screen.dart';
import 'package:flutter/material.dart';

part 'widgets/_body.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // App.init(context);
    return _Body();
  }
}
