import 'package:flutter/material.dart';
import 'login_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
        body: CustomPaint(
          painter: const _SignUpBackground(),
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
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(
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
                                style: TextStyle(fontSize: 15, color: Color(0xFF49158D)),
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
                  color: const Color(0xFF29105E),
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A caregiver or family member can help set up this account.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF514467),
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 24),
              _ProfileTextField(
                label: 'Patient’s full name',
                hint: 'Enter full name',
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
                  const darkPurple = Color(0xFF30106D);
                  const lightPurple = Color(0xFFEAE0FA);
                  const options = ['Female', 'Male', 'Other'];

                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: field.hasError
                            ? theme.colorScheme.error
                            : const Color(0xFFDDD5E8),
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
                          child: const Text(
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
                              const Text(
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
                                            onPressed: () => field.didChange(option),
                                            style: TextButton.styleFrom(
                                              backgroundColor: field.value == option
                                                  ? purple
                                                  : lightPurple,
                                              foregroundColor: field.value == option
                                                  ? Colors.white
                                                  : darkPurple,
                                              minimumSize: const Size(0, 48),
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 2,
                                              ),
                                              shape: const RoundedRectangleBorder(),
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
                                    style: TextStyle(color: theme.colorScheme.error),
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
                    color: const Color(0xFFFAF7FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDDD5E8)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAE0FA),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.date_range_outlined,
                          color: Color(0xFF30106D),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Date of birth',
                              style: TextStyle(
                                color: Color(0xFF30106D),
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
                                    ? const Color(0xFF71677D)
                                    : const Color(0xFF301E49),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 19,
                        color: Color(0xFF594674),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: Color(0xFF594674),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _ProfileTextField(
                label: 'Mobile phone number',
                hint: '+90 5XX XXX XX XX',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                autofillHint: AutofillHints.telephoneNumber,
                helper: 'We’ll send a code to verify this number.',
                validator: (value) {
                  final phone = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');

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
                  return CheckboxListTile(
                    value: field.value ?? false,
                    onChanged: (value) => field.didChange(value ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF602BE9),
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    title: const Text(
                      'I agree to the Terms of Service and Privacy Policy.',
                      style: TextStyle(fontSize: 14, color: Color(0xFF301E49)),
                    ),
                    subtitle: field.hasError
                        ? Text(
                      field.errorText!,
                      style: TextStyle(color: theme.colorScheme.error),
                    )
                        : null,
                  );
                },
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: const Color(0xFF503780),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  final validFields = _formKey.currentState!.validate();

                  if (_birthDate == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Select your date of birth.')),
                    );
                    return;
                  }

                  if (!validFields) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Your details are ready.')),
                  );
                },
                child: const Row(
                  children: [
                    SizedBox(width: 24),
                    Expanded(
                      child: Text(
                        'Create Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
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
class _SignUpBackground extends CustomPainter {
  const _SignUpBackground();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint();

    paint.color = const Color(0xFFFAF7FF);
    canvas.drawRect(Offset.zero & size, paint);

    // Açık lavanta katmanı üstten sağ kenara doğru iniyor.
    final topBackWave = Path()
      ..moveTo(w * 0.43, 0)
      ..cubicTo(w * 0.47, 29, w * 0.57, 48, w * 0.71, 51)
      ..cubicTo(w * 0.86, 55, w * 0.82, 126, w, 140)
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(topBackWave, Paint()..color = const Color(0xFFE9DCF8));

// İkinci katmanın kenarı farklı kıvrılıyor; iki ton da görünüyor.
    final topFrontWave = Path()
      ..moveTo(w * 0.53, 0)
      ..cubicTo(w * 0.58, 25, w * 0.63, 32, w * 0.75, 37)
      ..cubicTo(w * 0.89, 42, w * 0.88, 105, w, 118)
      ..lineTo(w, 0)
      ..close();

    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFFD5BCEF),
          Color(0xFFE4D3F7),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, 140));

    canvas.drawPath(topFrontWave, topPaint);

    // Arkadaki dalga: solda ve sağ kenarda biraz daha yüksek.
    final backWave = Path()
      ..moveTo(0, h - 60)
      ..cubicTo(w * 0.14, h - 58, w * 0.18, h - 12, w * 0.34, h - 23)
      ..cubicTo(w * 0.48, h - 34, w * 0.50, h - 51, w * 0.66, h - 31)
      ..cubicTo(w * 0.85, h - 7, w * 0.88, h - 44, w, h - 63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(backWave, Paint()..color = const Color(0xFFE9DCF8));

// Öndeki dalga: tepeleri hafif kaymış, tonu aşağıya doğru koyulaşıyor.
    final frontWave = Path()
      ..moveTo(0, h - 43)
      ..cubicTo(w * 0.12, h - 46, w * 0.20, h - 5, w * 0.35, h - 17)
      ..cubicTo(w * 0.51, h - 29, w * 0.55, h - 46, w * 0.70, h - 25)
      ..cubicTo(w * 0.84, h - 8, w * 0.93, h - 49, w, h - 52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFE4D3F7),
          Color(0xFFD5BCEF),
        ],
      ).createShader(Rect.fromLTWH(0, h - 64, w, 64));

    canvas.drawPath(frontWave, frontPaint);
  }

  @override
  bool shouldRepaint(_SignUpBackground oldDelegate) => false;
}

class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.keyboardType,
    required this.autofillHint,
    required this.validator,
    this.helper,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final String autofillHint;
  final FormFieldValidator<String> validator;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF30106D);
    final theme = Theme.of(context);
    final isPhone = keyboardType == TextInputType.phone;

    return FormField<String>(
      initialValue: '',
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF7FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: field.hasError
                      ? theme.colorScheme.error
                      : const Color(0xFFDDD5E8),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAE0FA),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: purple, size: 25),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      onChanged: field.didChange,
                      keyboardType: keyboardType,
                      textCapitalization: isPhone
                          ? TextCapitalization.none
                          : TextCapitalization.words,
                      textInputAction: isPhone
                          ? TextInputAction.done
                          : TextInputAction.next,
                      autofillHints: [autofillHint],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: purple,
                      ),
                      decoration: InputDecoration(
                        labelText: label,
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        floatingLabelStyle: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 18,
                          color: purple,
                          fontWeight: FontWeight.w600,
                        ),
                        hintText: hint,
                        hintStyle: theme.textTheme.bodyLarge?.copyWith(
                          color: const Color(0xFF71677D),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (field.hasError || helper != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 5),
                child: Text(
                  field.errorText ?? helper ?? '',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: field.hasError
                        ? theme.colorScheme.error
                        : const Color(0xFF514467),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}