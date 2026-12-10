import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';

/// Toast dari atas, 400ms ease, bertumpuk dan bisa diinterupsi (D3).
class Toast {
  static final _entries = <_ToastData>[];
  static OverlayEntry? _overlay;
  static final _notifier = ValueNotifier<List<_ToastData>>([]);

  static void show(BuildContext context, String message, {bool error = false}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _overlay ??= OverlayEntry(builder: (_) => const _ToastHost());
    if (!_overlay!.mounted) overlay.insert(_overlay!);
    final d = _ToastData(message, error, UniqueKey());
    _entries.insert(0, d);
    if (_entries.length > 3) _entries.removeLast();
    _notifier.value = List.of(_entries);
    Future.delayed(const Duration(milliseconds: 3200), () {
      _entries.remove(d);
      _notifier.value = List.of(_entries);
    });
  }

  static void success(BuildContext context, String m) => show(context, m);
  static void error(BuildContext context, String m) => show(context, m, error: true);
}

class _ToastData {
  _ToastData(this.message, this.error, this.key);
  final String message;
  final bool error;
  final Key key;
}

class _ToastHost extends StatelessWidget {
  const _ToastHost();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ValueListenableBuilder(
              valueListenable: Toast._notifier,
              builder: (context, list, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                for (final t in list) _ToastView(key: t.key, data: t),
              ]),
            ),
          ),
        ),
      );
}

class _ToastView extends StatelessWidget {
  const _ToastView({super.key, required this.data});
  final _ToastData data;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.fade(context, Motion.toast),
      curve: Motion.easeColor,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, reduced ? 0 : (1 - v) * -24), child: child),
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: data.error ? JK.red : JK.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(data.error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
                color: data.error ? Colors.white : const Color(0xFF34D399), size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(data.message,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}
