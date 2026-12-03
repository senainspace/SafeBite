import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colours from SafeBite_UI.html (green, Poppins design).
class AppColors {
  static const text = Color(0xFF1D2B4F);
  static const secondary = Color(0xFF51627A);
  static const primary = Color(0xFF1F7A5C);
  static const primaryDark = Color(0xFF17684D);
  static const primaryLight = Color(0xFF25825F);
  static const soft = Color(0xFFE3F6EE); // light green pill / nav highlight
  static const border = Color(0xFFE4EFEA);
  static const radioOff = Color(0xFFB9CCC4);
  static const dots = Color(0xFFB9D8CC);
  static const ringAccent = Color(0xFF9FF0CE);

  static const allergic = Color(0xFFA8261A);
  static const allergicSoft = Color(0xFFFDE8E6);
  static const unverifiedBar = Color(0xFFFFE8A8);
  static const unverifiedTop = Color(0xFF8A5A00);
  static const unverifiedBottom = Color(0xFF6E4700);

  static const coral = Color(0xFFE0766F);
  static const orange = Color(0xFFE89B45);
  static const teal = Color(0xFF4FA98A);
  static const red = Color(0xFFE0605A);
  static const lime = Color(0xFF7FBF5B);
  static const amber = Color(0xFFF2A03D);
  static const waiting = Color(0xFFC5D5CE);
  static const cameraBg = Color(0xFF14231F);
}

class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [AppColors.primaryLight, AppColors.primaryDark],
  );
  static const unverified = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [AppColors.unverifiedTop, AppColors.unverifiedBottom],
  );
  static const page = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.white, Color(0xFFE8F7F1)],
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, primary: AppColors.primary),
    scaffoldBackgroundColor: Colors.white,
  );
  return base.copyWith(
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: AppColors.secondary, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );
}

class AppText {
  static const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text);
  static const section =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4, color: AppColors.text);
  static const rowTitle =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4, color: AppColors.text);
  static const small =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4, color: AppColors.secondary);
  static const subtitle =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.4, color: AppColors.secondary);
}
