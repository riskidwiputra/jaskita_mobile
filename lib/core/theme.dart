import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warna dari PRD bagian C (referensi pemilik).
abstract final class JK {
  static const sidebar = Color(0xFF0F172A);
  static const bg = Color(0xFFF1F5F9);
  static const card = Colors.white;
  static const border = Color(0xFFE2E8F0);
  static const input = Color(0xFFF8FAFC);
  static const inputBorder = Color(0xFFCBD5E1);
  static const text = Color(0xFF1E293B);
  static const text2 = Color(0xFF475569);
  static const muted = Color(0xFF64748B);
  static const blue = Color(0xFF2563EB);
  static const blueSoft = Color(0xFFDBEAFE);
  static const blueText = Color(0xFF1D4ED8);
  static const green = Color(0xFF059669);
  static const greenSoft = Color(0xFFECFDF5);
  static const amber = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFFFBEB);
  static const amberText = Color(0xFFB45309);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);
  static const purple = Color(0xFF6D28D9);
  static const purpleSoft = Color(0xFFF5F3FF);
  static const lock = Color(0xFFEAB308);

  static const radiusCard = 16.0;
  static const radiusControl = 12.0;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: JK.blue, primary: JK.blue, surface: JK.card, error: JK.red),
    scaffoldBackgroundColor: JK.bg,
  );
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: JK.text, displayColor: JK.text);
  OutlineInputBorder ob(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(JK.radiusControl), borderSide: BorderSide(color: c, width: w));

  return base.copyWith(
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: JK.input,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: ob(JK.inputBorder),
      enabledBorder: ob(JK.inputBorder),
      focusedBorder: ob(JK.blue, 1.5),
      errorBorder: ob(JK.red),
      focusedErrorBorder: ob(JK.red, 1.5),
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
      labelStyle: const TextStyle(color: JK.text2, fontSize: 13, fontWeight: FontWeight.w600),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JK.radiusControl)),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: JK.text,
        side: const BorderSide(color: JK.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JK.radiusControl)),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(color: JK.border, space: 1, thickness: 1),
  );
}
