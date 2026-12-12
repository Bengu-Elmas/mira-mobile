import 'mira_preferences.dart';
import 'policy_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'services/auth_service.dart';

import 'mira_background.dart';
import 'profile_text_field.dart';
import 'verification_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  String _phoneNumber = '';
  bool _submitting = false;

  String? _validatePhone(String? value) {
    final phone = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');

    if (phone.isEmpty) return 'Enter your mobile number.';
    if (!RegExp(r'^(?:\+90|0)?5[0-9]{9}$').hasMatch(phone)) {
      return 'Enter a mobile number like +90 532 123 45 67.';
    }
    return null;
  }

  Future<void> _continue() async {
    if (_submitting) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _submitting = true);

    try {
      await AuthService.instance.startLogin(_phoneNumber);

      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const VerificationScreen()),
      );

      AuthService.instance.cancelVerification();
    } catch (error) {
      if (!mounted) return;

      final message = error is StateError
          ? error.message
          : 'Unable to log in. Check your phone number.';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.sizeOf(context);
    final logoSize = (screenSize.width * 0.29).clamp(100.0, 140.0).toDouble();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: miraPrefs.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: CustomPaint(
        painter: miraPrefs.dark
            ? null
            : const MiraBackground(bottomWaveScale: 1.6),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                alignment: Alignment.topCenter,
                constraints: BoxConstraints(
                  minHeight: screenSize.height * 0.51,
                ),
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 80),
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/mira/landscape.png'),
                    fit: BoxFit.fill,
                  ),
                ),
                child: Column(
                  children: [
                    SvgPicture.asset(
                      'assets/mira/logo.svg',
                      width: logoSize,
                      height: logoSize,
                      excludeFromSemantics: true,
                    ),
                    Text(
                      'MIRA',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: const Color(0xFF30106D),
                        fontWeight: FontWeight.w700,
                        height: 1.12,
                      ),
                    ),
                    Text(
                      'Mind & Recall Assistant',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF30106D),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Gentle reminders\nfor brighter days.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF30106D),
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 88),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileTextField(
                        label: 'Mobile phone number',
                        onChanged: (value) => _phoneNumber = value.trim(),
                        hint: '+90 5XX XXX XX XX',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        autofillHint: AutofillHints.telephoneNumber,
                        validator: _validatePhone,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'You’ll see a demo code on the next screen.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: miraPrefs.muted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _submitting ? null : _continue,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(58),
                          backgroundColor: const Color(0xFF533383),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(width: 24),
                            Expanded(
                              child: Text(
                                'Continue',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(Icons.arrow_forward_rounded, size: 24),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Don’t have an account?'),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pushNamed('/signup');
                            },
                            child: Text(
                              'Sign Up',
                              style: TextStyle(
                                color: miraPrefs.accent,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationColor: miraPrefs.accent,
                                decorationThickness: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const PrivacyLink(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
