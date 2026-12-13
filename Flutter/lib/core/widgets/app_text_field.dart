import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData prefixIcon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final String? actionLabel;
  final VoidCallback? onAction;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final String? errorText;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.obscure = false,
    this.onToggleObscure,
    this.actionLabel,
    this.onAction,
    this.controller,
    this.keyboardType,
    this.errorText,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final err = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c.danger),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppText.body(12, c.textSecondary, w: FontWeight.w500, ls: 0.24)),
              if (actionLabel != null)
                GestureDetector(
                  onTap: onAction,
                  child: Text(actionLabel!, style: AppText.body(11, c.link, w: FontWeight.w500, ls: 0.33)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLength: maxLength,
          maxLines: obscure ? 1 : maxLines,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: AppText.body(14, c.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            errorText: errorText,
            errorStyle: AppText.body(11, c.danger),
            errorBorder: err,
            focusedErrorBorder: err,
            prefixIcon: Icon(prefixIcon, size: 18, color: c.textSecondary),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
              onPressed: onToggleObscure,
              icon: Icon(
                obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 18,
                color: c.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}