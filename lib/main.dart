
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'sign_up_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'mira_preferences.dart';

import 'models/user.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await miraPrefs.load();

  final currentUser =
      await AuthService.instance.getCurrentUser();

  runApp(MyApp(initialUser: currentUser));
}

class MyApp extends StatelessWidget {
  const gitMyApp({super.key, this.initialUser});

  final User? initialUser;

  @override
  Widget build(BuildContext context) {
    final user = initialUser;

    return MaterialApp(
      title: 'MIRA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.lexendTextTheme(
          Theme.of(context).textTheme,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF67509A),
        ),
      ),
      home: user == null
          ? const LoginScreen()
          : HomeScreen(
              displayName: user.fullName,
              birthDate: DateTime.parse(user.birthDate),
              gender: user.gender,
            ),
      routes: {
        '/signup': (context) => const SignUpScreen(),
      },
    );
  }
}
