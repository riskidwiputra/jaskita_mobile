import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Warna dan ikon untuk satu jenis aksi transaksi.
class NadaAksi {
  const NadaAksi(this.warna, this.lembut, this.teks, this.ikon);
  final Color warna, lembut, teks;
  final IconData ikon;

  static const kembali = NadaAksi(JK.amber, JK.amberSoft, JK.amberText, Icons.assignment_return_rounded);
  static const ambil = NadaAksi(JK.blue, JK.blueSoft, JK.blueText, Icons.shopping_bag_rounded);
  static const ubah = NadaAksi(JK.purple, JK.purpleSoft, JK.purple, Icons.edit_note_rounded);
  static const batal = NadaAksi(JK.green, JK.greenSoft, JK.green, Icons.settings_backup_restore_rounded);
  static const bahaya = NadaAksi(JK.red, JK.redSoft, JK.red, Icons.delete_forever_rounded);
}

/// Peringatan sebelum aksi transaksi dijalankan, supaya tidak tertekan tidak sengaja.
///
/// Menampilkan ringkasan (penyewa, barang, uang) dan, bila [centang] diisi, tombol aksi
/// baru aktif setelah kotak pernyataan dicentang. Mengembalikan true bila dikonfirmasi.
Future<bool> konfirmasiAksi(
  BuildContext context, {
  required NadaAksi nada,
  required String judul,
  required String pesan,
  required String aksi,
  List<(String, String)> ringkasan = const [],
  String? catatan,
  String? centang,
}) async {
  final r = await showJkDialog<bool>(
    context,
    (_) => _DialogKonfirmasi(
      nada: nada,
      judul: judul,
      pesan: pesan,
      aksi: aksi,
      ringkasan: ringkasan,
      catatan: catatan,
      centang: centang,
    ),
  );
  return r ?? false;
}

class _DialogKonfirmasi extends StatefulWidget {
  const _DialogKonfirmasi({
    required this.nada,
    required this.judul,
    required this.pesan,
    required this.aksi,
    required this.ringkasan,
    this.catatan,
    this.centang,
  });
  final NadaAksi nada;
  final String judul, pesan, aksi;
  final List<(String, String)> ringkasan;
  final String? catatan, centang;

  @override
  State<_DialogKonfirmasi> createState() => _DialogKonfirmasiState();
}

class _DialogKonfirmasiState extends State<_DialogKonfirmasi> {
  bool _yakin = false;

  bool get _boleh => widget.centang == null || _yakin;

  @override
  Widget build(BuildContext context) {
    final n = widget.nada;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 440,
        margin: const EdgeInsets.all(20),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: JK.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x330F172A), blurRadius: 40, offset: Offset(0, 18))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Kepala berwarna dengan ikon besar.
          Container(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [n.lembut, JK.card],
              ),
            ),
            child: Column(children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: n.warna.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: n.warna.withValues(alpha: 0.35), width: 2),
                ),
                child: Center(
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(color: n.warna, shape: BoxShape.circle),
                    child: Icon(n.ikon, color: Colors.white, size: 28),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(widget.judul,
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: JK.text)),
              const SizedBox(height: 6),
              Text(widget.pesan, textAlign: TextAlign.center, style: const TextStyle(color: JK.text2, height: 1.45, fontSize: 14)),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (widget.ringkasan.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: JK.input,
                      borderRadius: BorderRadius.circular(JK.radiusControl),
                      border: Border.all(color: JK.border),
                    ),
                    child: Column(children: [
                      for (final (i, (label, nilai)) in widget.ringkasan.indexed) ...[
                        if (i > 0) const Divider(height: 1, color: JK.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            SizedBox(width: 110, child: Text(label, style: const TextStyle(color: JK.muted, fontSize: 13))),
                            Expanded(
                              child: Text(nilai,
                                  textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            ),
                          ]),
                        ),
                      ],
                    ]),
                  ),
                if (widget.catatan != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: n.lembut, borderRadius: BorderRadius.circular(JK.radiusControl)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.info_rounded, size: 18, color: n.teks),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.catatan!, style: TextStyle(color: n.teks, fontWeight: FontWeight.w600, fontSize: 13, height: 1.4))),
                    ]),
                  ),
                ],
                if (widget.centang != null) ...[
                  const SizedBox(height: 12),
                  Pressable(
                    semanticLabel: widget.centang!,
                    onTap: () => setState(() => _yakin = !_yakin),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _yakin ? n.lembut : JK.card,
                        borderRadius: BorderRadius.circular(JK.radiusControl),
                        border: Border.all(color: _yakin ? n.warna : JK.inputBorder, width: _yakin ? 2 : 1),
                      ),
                      child: Row(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _yakin ? n.warna : JK.card,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: _yakin ? n.warna : JK.inputBorder, width: 2),
                          ),
                          child: _yakin ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(widget.centang!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: n.warna,
                    foregroundColor: n == NadaAksi.kembali ? JK.sidebar : Colors.white,
                    disabledBackgroundColor: n.warna.withValues(alpha: 0.3),
                    disabledForegroundColor: Colors.white,
                  ),
                  onPressed: _boleh ? () => Navigator.pop(context, true) : null,
                  icon: Icon(_boleh ? Icons.check_circle_rounded : Icons.lock_rounded, size: 20),
                  label: Text(widget.aksi, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
