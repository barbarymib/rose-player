import 'package:flutter/material.dart';
import 'package:rose_player/presentation/theme/app_theme.dart';

class GradientTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final int? maxLines;
  final TextAlign textAlign;
  final TextStyle? style;
  final InputDecoration? decoration;

  const GradientTextField({
    Key? key,
    this.controller,
    required this.hintText,
    this.keyboardType,
    this.obscureText = false,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.style,
    this.decoration,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.inputGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLength: maxLength,
        onChanged: onChanged,
        onTap: onTap,
        readOnly: readOnly,
        maxLines: maxLines,
        textAlign: textAlign,
        style: style ?? theme.textTheme.bodyLarge?.copyWith(
          color: Colors.white,
        ),
        decoration: decoration ?? InputDecoration(
          hintText: hintText,
          hintStyle: theme.textTheme.bodyLarge?.copyWith(
            color: Colors.white.withOpacity(0.5),
          ),
          prefixIcon: prefixIcon != null ? IconTheme(
            data: IconThemeData(color: Colors.white.withOpacity(0.7)),
            child: prefixIcon!,
          ) : null,
          suffixIcon: suffixIcon != null ? IconTheme(
            data: IconThemeData(color: Colors.white.withOpacity(0.7)),
            child: suffixIcon!,
          ) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}