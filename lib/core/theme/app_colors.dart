import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors - Rose Technology Brand
  static const Color primary = Color(0xFFFF1493); // Deep Pink
  static const Color primaryDark = Color(0xFFCC1078);
  static const Color primaryLight = Color(0xFFFF69B4);
  
  // Secondary Colors
  static const Color secondary = Color(0xFF00D4FF); // Electric Blue
  static const Color secondaryDark = Color(0xFF00A8CC);
  static const Color secondaryLight = Color(0xFF33DDFF);
  
  // Accent Colors
  static const Color accent = Color(0xFFAD00FF); // Purple
  static const Color accentLight = Color(0xFFD966FF);
  
  // Background Colors
  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color surfaceDark = Color(0xFF1A1A1A);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  
  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB3B3B3);
  static const Color textDisabled = Color(0xFF666666);
  
  // Status Colors
  static const Color success = Color(0xFF00FF88);
  static const Color warning = Color(0xFFFFB800);
  static const Color error = Color(0xFFFF4444);
  static const Color info = Color(0xFF2196F3);
  
  // Gradient Colors
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF2A2A2A), Color(0xFF0A0A0A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient neonGradient = LinearGradient(
    colors: [primary, accent, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}