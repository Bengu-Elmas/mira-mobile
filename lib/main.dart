import 'package:flutter/material.dart';
import 'sign_up_screen.dart';
import 'login_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import 'mira_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await miraPrefs.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MIRA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.lexendTextTheme(Theme.of(context).textTheme),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF67509A),
        ),
      ),
      home: const LoginScreen(),
      routes: {
        '/signup': (context) => const SignUpScreen(),
      },
    );
  }
}