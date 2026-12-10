import 'package:flutter/widgets.dart';

/// Token motion dari PRD bagian D2. Tidak ada ease-in di UI.
abstract final class Motion {
  static const easeOut = Cubic(0.23, 1, 0.32, 1); // masuk/keluar
  static const easeInOut = Cubic(0.77, 0, 0.175, 1); // bergerak di layar
  static const easeDrawer = Cubic(0.32, 0.72, 0, 1); // sheet
  static const easeColor = Cubic(0.25, 0.1, 0.25, 1); // perubahan warna

  static const press = Duration(milliseconds: 160);
  static const release = Duration(milliseconds: 100);
  static const small = Duration(milliseconds: 180);
  static const dialog = Duration(milliseconds: 200);
  static const panel = Duration(milliseconds: 240);
  static const chart = Duration(milliseconds: 280);
  static const sheet = Duration(milliseconds: 420);
  static const toast = Duration(milliseconds: 400);
  static const firstChart = Duration(milliseconds: 600);

  static final spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 400, ratio: 0.8);

  /// Jika pengguna mematikan animasi: tanpa perpindahan posisi, fade maksimal 150ms.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration fade(BuildContext context, Duration d) =>
      reduced(context) && d > const Duration(milliseconds: 150) ? const Duration(milliseconds: 150) : d;
}
