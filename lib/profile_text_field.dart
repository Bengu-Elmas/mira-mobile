import 'mira_preferences.dart';
import 'package:flutter/material.dart';

class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.keyboardType,
    required this.autofillHint,
    required this.validator,
    this.helper,
    this.onChanged,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final String autofillHint;
  final FormFieldValidator<String> validator;
  final String? helper;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final purple = miraPrefs.accent;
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
                color: miraPrefs.page,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: field.hasError
                      ? theme.colorScheme.error
                      : miraPrefs.edge,
                ),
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
                    child: Icon(icon, color: purple, size: 25),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      onChanged: (text) {
                        field.didChange(text);
                        onChanged?.call(text);
                      },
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
                          color: miraPrefs.muted,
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
                        : miraPrefs.muted,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
