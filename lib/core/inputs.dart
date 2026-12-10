import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'theme.dart';
import 'widgets.dart';

/// Format ribuan saat mengetik: 150000 -> 150.000.
class RibuanFormatter extends TextInputFormatter {
  final _f = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final t = _f.format(int.parse(digits));
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

String ribuan(int n) => n <= 0 ? '' : NumberFormat.decimalPattern('id_ID').format(n);

/// Isian berlabel dengan pesan error di bawahnya.
class JkField extends StatelessWidget {
  const JkField({
    super.key,
    required this.label,
    this.wajib = false,
    this.initial,
    this.controller,
    this.onChanged,
    this.error,
    this.hint,
    this.keyboard,
    this.rupiah = false,
    this.maxLines = 1,
    this.suffix,
    this.formatters,
    this.textInputAction,
  });

  final String label;
  final bool wajib, rupiah;
  final String? initial, error, hint, suffix;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboard;
  final int maxLines;
  final List<TextInputFormatter>? formatters;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldLabel(label, wajib: wajib),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initial : null,
          onChanged: onChanged,
          maxLines: maxLines,
          textInputAction: textInputAction,
          keyboardType: rupiah ? TextInputType.number : keyboard,
          inputFormatters: rupiah ? [RibuanFormatter()] : formatters,
          style: TextStyle(fontSize: 14, fontWeight: rupiah ? FontWeight.w700 : FontWeight.w500, color: JK.text),
          decoration: InputDecoration(
            hintText: hint,
            errorText: error,
            errorMaxLines: 3,
            prefixText: rupiah ? 'Rp ' : null,
            suffixText: suffix,
            prefixStyle: const TextStyle(color: JK.muted, fontWeight: FontWeight.w600),
          ),
        ),
      ]);
}

/// Garis putus-putus kuning untuk barang terkunci.
class DashedBorder extends StatelessWidget {
  const DashedBorder({super.key, required this.child, this.color = JK.lock, this.radius = JK.radiusCard});
  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(foregroundPainter: _Dash(color, radius), child: child);
}

class _Dash extends CustomPainter {
  _Dash(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dash old) => old.color != color;
}
