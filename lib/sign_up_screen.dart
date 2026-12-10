import 'mira_preferences.dart';
import 'mira_background.dart';

import 'package:flutter/material.dart';

import 'policy_screen.dart';
import 'profile_text_field.dart';
import 'verification_screen.dart';
import 'services/auth_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  String _name = '';
  String _phoneNumber = '';
  bool _submitting = false;
  String? _gender;
  final _formKey = GlobalKey<FormState>();
  DateTime? _birthDate;

  Future<void> _pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? today,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select date of birth',
    );

    if (picked == null || !mounted) return;
    setState(() => _birthDate = picked);
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomPaint(
        painter: miraPrefs.dark ? null : const MiraBackground(),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              children: [
                Material(
                  color: const Color(0xFFE4CCFA),
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 32,
                            color: Color(0xFF49158D),
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            margin: const EdgeInsets.only(left: 6, right: 16),
                            color: const Color(0xFFAA80CE),
                          ),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Already have an account?',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Color(0xFF49158D),
                                  ),
                                ),
                                Text(
                                  'LOG IN!',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF30106D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Create an Account',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: miraPrefs.ink,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'A caregiver or family member can help set up this account.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: miraPrefs.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 24),
                ProfileTextField(
                  label: 'Patient’s full name',
                  hint: 'Enter full name',
                  onChanged: (value) => _name = value.trim(),
                  icon: Icons.person_outline,
                  keyboardType: TextInputType.name,
                  autofillHint: AutofillHints.name,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter your full name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FormField<String>(
                  validator: (value) =>
                      value == null ? 'Select a gender option.' : null,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  builder: (field) {
                    const purple = Color(0xFF602BE9);
                    final darkPurple = miraPrefs.ink;
                    final lightPurple = miraPrefs.tint;
                    const options = ['Female', 'Male', 'Other'];

                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: miraPrefs.page,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: field.hasError
                              ? theme.colorScheme.error
                              : miraPrefs.edge,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: lightPurple,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '⚥',
                              style: TextStyle(
                                fontSize: 28,
                                height: 1,
                                color: darkPurple,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Gender',
                                  style: TextStyle(
                                    color: darkPurple,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Row(
                                    children: [
                                      for (final option in options)
                                        Expanded(
                                          child: Semantics(
                                            selected: field.value == option,
                                            child: TextButton(
                                              onPressed: () {
                                                _gender = option;
                                                field.didChange(option);
                                              },
                                              style: TextButton.styleFrom(
                                                backgroundColor:
                                                    field.value == option
                                                    ? purple
                                                    : lightPurple,
                                                foregroundColor:
                                                    field.value == option
                                                    ? Colors.white
                                                    : darkPurple,
                                                minimumSize: const Size(0, 48),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 2,
                                                    ),
                                                shape:
                                                    const RoundedRectangleBorder(),
                                              ),
                                              child: Text(option),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (field.hasError)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      field.errorText!,
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickBirthDate,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: miraPrefs.page,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: miraPrefs.edge),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: miraPrefs.tint,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            Icons.date_range_outlined,
                            color: miraPrefs.ink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Date of birth',
                                style: TextStyle(
                                  color: miraPrefs.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _birthDate == null
                                    ? 'DD / MM / YYYY'
                                    : '${_birthDate!.day.toString().padLeft(2, '0')} / '
                                          '${_birthDate!.month.toString().padLeft(2, '0')} / '
                                          '${_birthDate!.year}',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: _birthDate == null
                                      ? miraPrefs.muted
                                      : miraPrefs.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 19,
                          color: miraPrefs.muted,
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: miraPrefs.muted,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ProfileTextField(
                  label: 'Mobile phone number',
                  onChanged: (value) => _phoneNumber = value.trim(),
                  hint: '+90 5XX XXX XX XX',
                  icon: Icons.phone,
                  keyboardType: TextInputType.phone,
                  autofillHint: AutofillHints.telephoneNumber,
                  helper: 'You’ll see a demo code on the next screen.',
                  validator: (value) {
                    final phone = (value ?? '').replaceAll(
                      RegExp(r'[\s()-]'),
                      '',
                    );

                    if (phone.isEmpty) return 'Enter your mobile number.';
                    if (!RegExp(r'^(?:\+90|0)?5[0-9]{9}$').hasMatch(phone)) {
                      return 'Enter a mobile number like +90 532 123 45 67.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                FormField<bool>(
                  initialValue: false,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (accepted) => accepted == true
                      ? null
                      : 'Please accept the terms to continue.',
                  builder: (field) {
                    return TermsAgreement(
                      accepted: field.value ?? false,
                      onChanged: (value) => field.didChange(value),
                      error: field.errorText,
                    );
                  },
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: const Color(0xFF503780),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : () async {
                          FocusScope.of(context).unfocus();

                          final validFields = _formKey.currentState!.validate();

                          if (_birthDate == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Select your date of birth.'),
                              ),
                            );
                            return;
                          }

                          if (!validFields || _gender == null) return;

                          setState(() => _submitting = true);

                          try {
                            await AuthService.instance.startRegistration(
                              fullName: _name,
                              gender: _gender!,
                              birthDate: _birthDate!
                                  .toIso8601String()
                                  .split('T')
                                  .first,
                              phoneNumber: _phoneNumber,
                            );

                            if (!mounted) return;

                            await Navigator.of(this.context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => VerificationScreen(
                                  name: _name,
                                  birthDate: _birthDate,
                                  gender: _gender,
                                ),
                              ),
                            );

                            AuthService.instance.cancelVerification();
                          } catch (error) {
                            if (!mounted) return;

                            final message = error is StateError
                                ? error.message
                                : 'Unable to create account. Check your information.';

                            ScaffoldMessenger.of(this.context)
                                .showSnackBar(SnackBar(content: Text(message)));
                          } finally {
                            if (mounted) {
                              setState(() => _submitting = false);
                            }
                          }
                        },
                  child: const Row(
                    children: [
                      SizedBox(width: 24),
                      Expanded(
                        child: Text(
                          'Create Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, size: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
