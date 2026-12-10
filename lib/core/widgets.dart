import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';

/// Tekan: scale 0.97 dalam 160ms; lepas 100ms (asimetris, D3).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.semanticLabel});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down && !reduced ? 0.97 : 1,
            duration: _down ? Motion.press : Motion.release,
            curve: Motion.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class JkCard extends StatelessWidget {
  const JkCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color, this.borderColor});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color, borderColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? JK.card,
          borderRadius: BorderRadius.circular(JK.radiusCard),
          border: Border.all(color: borderColor ?? JK.border),
        ),
        child: child,
      );
}

/// Badge status transaksi: Booking ungu, Berjalan amber, Terlambat merah, Selesai hijau.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.terlambatHari = 0});
  final String status;
  final int terlambatHari;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      'booking' => ('Booking', JK.purple, JK.purpleSoft),
      'terlambat' => (terlambatHari > 0 ? 'Terlambat $terlambatHari hari' : 'Terlambat', JK.red, JK.redSoft),
      'selesai' => ('Selesai', JK.green, JK.greenSoft),
      _ => ('Berjalan', JK.amberText, JK.amberSoft),
    };
    return Pill(label: label, fg: fg, bg: bg, dot: true);
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, required this.fg, required this.bg, this.dot = false});
  final String label;
  final Color fg, bg;
  final bool dot;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (dot) ...[
            Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

class UkuranBadge extends StatelessWidget {
  const UkuranBadge(this.ukuran, {super.key});
  final String? ukuran;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: JK.blueSoft, borderRadius: BorderRadius.circular(8)),
        child: Text(ukuran == null || ukuran!.isEmpty ? '-' : ukuran!,
            style: const TextStyle(color: JK.blueText, fontSize: 12, fontWeight: FontWeight.w800)),
      );
}

/// Ikon pakaian per type, warna mengikuti mockup.
class ItemIcon extends StatelessWidget {
  const ItemIcon(this.type, {super.key, this.size = 44});
  final String? type;
  final double size;

  static (IconData, Color) of(String? type) => switch (type) {
        'Jas Pria' => (Icons.checkroom_rounded, const Color(0xFF1E3A8A)),
        'Celana Pria' => (Icons.straighten_rounded, const Color(0xFF1E40AF)),
        'Jas Wanita' => (Icons.checkroom_rounded, const Color(0xFFB8A47E)),
        'Celana Wanita' => (Icons.straighten_rounded, const Color(0xFF78716C)),
        'Rok Wanita' => (Icons.change_history_rounded, const Color(0xFF27272A)),
        'Dasi' => (Icons.style_rounded, const Color(0xFF7F1D1D)),
        _ => (Icons.inventory_2_rounded, JK.muted),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = of(type);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(size * 0.27)),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

/// Segmented control: berpindah instan (dipakai puluhan kali per hari).
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged, this.expand = false});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final (v, label) in items)
        _wrap(Pressable(
          onTap: () => onChanged(v),
          semanticLabel: label,
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: v == value ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: v == value ? Border.all(color: JK.border) : null,
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: v == value ? JK.text : JK.muted)),
          ),
        )),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: JK.bg, borderRadius: BorderRadius.circular(JK.radiusControl), border: Border.all(color: JK.border)),
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: children),
    );
  }

  Widget _wrap(Widget w) => expand ? Expanded(child: w) : w;
}

/// Chip pilihan (filter type, jaminan, metode).
class ChoiceChipJk extends StatelessWidget {
  const ChoiceChipJk({super.key, required this.label, required this.selected, required this.onTap, this.dark = false});
  final String label;
  final bool selected, dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selBg = dark ? JK.sidebar : JK.blueSoft;
    final selFg = dark ? Colors.white : JK.blueText;
    final selBorder = dark ? JK.sidebar : JK.blue;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: Motion.small,
        curve: Motion.easeColor,
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? selBg : JK.input,
          borderRadius: BorderRadius.circular(JK.radiusControl),
          border: Border.all(color: selected ? selBorder : JK.border),
        ),
        // widthFactor 1: chip selebar teksnya di Wrap, tetap memenuhi lebar bila di dalam Expanded.
        child: Align(
          widthFactor: 1,
          child: Text(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? selFg : JK.text2)),
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.wajib = false});
  final String text;
  final bool wajib;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(text: text, children: [
          if (wajib) const TextSpan(text: ' *', style: TextStyle(color: JK.red)),
        ]), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: JK.text2)),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: JK.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: JK.border)),
                child: Icon(icon, color: JK.muted),
              ),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(body, textAlign: TextAlign.center, style: const TextStyle(color: JK.muted, fontSize: 14, height: 1.45)),
              if (action != null) ...[const SizedBox(height: 16), action!],
            ]),
          ),
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Data belum bisa dimuat',
        body: message,
        action: OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
      );
}

/// Dialog dari tengah: scale 0.95 ke 1 + fade 200ms easeOut, latar gelap fade.
Future<T?> showJkDialog<T>(BuildContext context, WidgetBuilder builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: const Color(0x800F172A),
    transitionDuration: Motion.dialog,
    pageBuilder: (ctx, a, b) => SafeArea(child: Center(child: Builder(builder: builder))),
    transitionBuilder: (ctx, a, b, child) {
      final c = CurvedAnimation(parent: a, curve: Motion.easeOut, reverseCurve: Motion.easeOut.flipped);
      final reduced = Motion.reduced(ctx);
      return FadeTransition(
        opacity: c,
        child: reduced ? child : ScaleTransition(scale: Tween(begin: 0.95, end: 1.0).animate(c), child: child),
      );
    },
  );
}

class JkDialog extends StatelessWidget {
  const JkDialog({super.key, required this.title, required this.child, required this.actions, this.width = 440});
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Container(
          width: width,
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: JK.card, borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: child)),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(width: 10), Flexible(child: a)],
            ]),
          ]),
        ),
      );
}

Future<bool> konfirmasi(BuildContext context,
    {required String judul, required String isi, required String aksi, bool bahaya = true}) async {
  final r = await showJkDialog<bool>(
    context,
    (ctx) => JkDialog(
      title: judul,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: bahaya ? JK.red : JK.blue),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(aksi),
        ),
      ],
      child: Text(isi, style: const TextStyle(color: JK.text2, height: 1.45)),
    ),
  );
  return r ?? false;
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.size = 13});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(color: JK.muted, fontSize: size));
}
