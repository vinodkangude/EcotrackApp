import 'dart:developer';

import 'package:ecotrack/view/login_screen.dart';

import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

void main() {
  log('App started');
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, screenType) {
        return MaterialApp(home: LoginScreen());
      },
    );
  }
}
