import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract class AppColors {
  // ── Surface ─────────────────────────────────
  static const Color surface  = Color(0xFF1A1A1A);
  static const Color surface2 = Color(0xFF2A2A2A);

  // ── Text ────────────────────────────────────
  static const Color txt1 = Color(0xFFE5E7EB);
  static const Color txt2 = Color(0xFF9CA3AF);
  static const Color txt3 = Color(0xFF6B7280);

  // ── Semantic ────────────────────────────────
  static const Color aqua   = Color(0xFF00D9FF);
  static const Color aquaDim = Color(0xFF0FA9A7);
  static const Color success = Color(0xFF10B981);
  static const Color error   = Color(0xFFEF4444);
  static const Color warn    = Color(0xFFF59E0B);

  // ── Neutral ─────────────────────────────────
  static const Color border  = Color(0xFF3A3A3A);
  static const Color divider = Color(0xFF2A2A2A);
}

abstract class AppTheme {
  static ThemeData dark() {
    final base = ThemeData.dark();
    return base.copyWith(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surface,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.txt1,
        elevation: 0,
      ),
      textTheme: GoogleFonts.nunitoSansTextTheme(base.textTheme),
      extensions: [
        AppColorScheme(),
      ],
    );
  }
}

class AppColorScheme extends ThemeExtension<AppColorScheme> {
  @override
  ThemeExtension<AppColorScheme> copyWith() => this;

  @override
  ThemeExtension<AppColorScheme> lerp(
    covariant ThemeExtension<AppColorScheme>? other,
    double t,
  ) =>
      this;
}
