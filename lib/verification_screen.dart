import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'mira_background.dart';
import 'mira_preferences.dart';
import 'home_screen.dart';
import 'services/auth_service.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, this.name, this.birthDate, this.gender});
  final String? name, gender;
  final DateTime? birthDate;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  //static const _demoCode = '123456';
  bool _verifying = false;
  final _code = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_verifying) return;

    if (_code.text.length != 6) {
      setState(() => _error = 'Enter all 6 digits.');
      _focus.requestFocus();
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final user = await AuthService.instance.verifyOtp(_code.text);

      if (!mounted) return;

      _focus.unfocus();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(
            displayName: user.fullName,
            birthDate: DateTime.parse(user.birthDate),
            gender: user.gender,
          ),
        ),
        (route) => false,
      );
    } on ArgumentError {
      if (!mounted) return;

      setState(() {
        _error = 'That code is incorrect. Try 123456.';
      });

      _focus.requestFocus();

      _code.selection = const TextSelection(baseOffset: 0, extentOffset: 6);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Verification failed. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _verifying = false);
      }
    }
  }

  Widget _boxes() {
    final p = miraPrefs;
    return Stack(
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([_code, _focus]),
          builder: (context, _) {
            final value = _code.text;
            final pos = _code.selection.isValid
                ? _code.selection.extentOffset
                : value.length;
            return ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: 7),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i < value.length ? p.tint : p.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _error != null
                                ? p.danger
                                : _focus.hasFocus && i == pos.clamp(0, 5)
                                ? p.accent
                                : p.edge,
                            width: _focus.hasFocus && i == pos.clamp(0, 5)
                                ? 2.5
                                : 1.4,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            i < value.length ? value[i] : '•',
                            style: TextStyle(
                              fontSize: i < value.length ? 28 : 22,
                              fontWeight: FontWeight.w700,
                              color: i < value.length ? p.ink : p.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        Positioned.fill(
          child: Semantics(
            label: 'Six-digit verification code',
            child: TextField(
              controller: _code,
              focusNode: _focus,
              autofocus: true,
              autofillHints: const [AutofillHints.oneTimeCode],
              style: const TextStyle(color: Colors.transparent),
              showCursor: false,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(
                border: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(vertical: 20),
              ),
              onTap: () => _code.selection = TextSelection.collapsed(
                offset: _code.text.length,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _verify(),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(
    builder: (context) {
      final p = miraPrefs;
      return Scaffold(
        body: CustomPaint(
          painter: p.dark ? null : const MiraBackground(),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 70),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Go back',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Enter verification code',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'For this demo, enter the code 123456.',
                  style: TextStyle(fontSize: 17, color: p.muted),
                ),
                const SizedBox(height: 26),
                _boxes(),
                if (_error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        _error!,
                        style: TextStyle(color: p.danger, fontSize: 16),
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      _code.clear();
                      _focus.requestFocus();
                      setState(() => _error = null);
                    },
                    child: Text(
                      'Clear code',
                      style: TextStyle(color: p.accent),
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _verifying ? null : _verify,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: p.button,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Verify code',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
