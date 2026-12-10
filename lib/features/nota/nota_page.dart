import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/adaptive.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/toast.dart';
import '../../core/widgets.dart';
import '../transaksi/transaksi_data.dart';

/// Isi nota yang sama untuk pratinjau dan PDF. Tanpa harga per barang.
class _IsiNota {
  _IsiNota(Nota n) : t = n.transaksi, judul = n.judul, tanggal = n.tanggal;
  final Transaksi t;
  final String judul, tanggal;

  String _d(DateTime? d) => d == null ? '-' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  List<(String, String)> get info => [
        ('No. transaksi', '#${t.id}'),
        ('Tanggal nota', tanggal),
        ('Penyewa', t.namaPenyewa),
        if (t.noHp != null) ('No. HP', t.noHp!),
        ('Jaminan', t.jaminan),
        (t.booking ? 'Tanggal ambil' : 'Tanggal sewa', _d(t.tanggalSewa)),
        ('Batas kembali', _d(t.tanggalKembali)),
        if (t.tanggalKunci != null) ('Barang dikunci mulai', _d(t.tanggalKunci)),
      ];

  List<(String, String, int)> get bayar {
    final dp = t.pembayaran.where((p) => p.jenis == 'dp').firstOrNull;
    return [
      ('Total sewa', rupiah(t.harga), 1),
      if (t.skema == 'dp' && dp != null) ('DP${dp.metode == null ? '' : ' (${dp.metode})'}', rupiah(dp.jumlah), 0),
      if (t.sisa > 0)
        (t.booking ? 'Sisa saat barang diambil' : 'Sisa saat barang kembali', rupiah(t.sisa), 2)
      else
        ('Status bayar', 'Lunas', 0),
      if (t.selesai) ('Status', 'Selesai, kembali ${_d(t.tanggalKembaliAktual)}', 0),
    ];
  }

  String get footer => t.booking
      ? 'Tunjukkan nota ini saat mengambil barang. Booking tanpa pengambilan dianggap batal, DP tidak kembali.'
      : 'Terima kasih sudah menyewa di JasKita. Kembalikan barang paling lambat tanggal batas kembali.';

  Future<Uint8List> pdf() async {
    final doc = pw.Document(title: 'Nota #${t.id}');
    pw.Widget row(String k, String v, {bool bold = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(k, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            pw.SizedBox(width: 8),
            pw.Expanded(child: pw.Text(v, textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: bold ? 10 : 8, fontWeight: bold ? pw.FontWeight.bold : null))),
          ]),
        );
    pw.Widget garis() => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.6),
        );
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.roll80.copyWith(marginLeft: 8, marginRight: 8, marginTop: 10, marginBottom: 10),
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Center(child: pw.Text('JASKITA', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, letterSpacing: 1))),
        pw.Center(child: pw.Text(judul, style: const pw.TextStyle(fontSize: 9))),
        pw.Center(child: pw.Text('Sewa jas pria dan wanita', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700))),
        garis(),
        for (final (k, v) in info) row(k, v),
        garis(),
        pw.Text('Barang disewa', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        for (final b in t.barang)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(b.nama, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
              pw.Text('${b.kode ?? '-'}, ukuran ${b.ukuran ?? '-'}', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
            ]),
          ),
        garis(),
        for (final (k, v, w) in bayar) row(k, v, bold: w > 0),
        garis(),
        pw.Text(footer, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
      ]),
    ));
    return doc.save();
  }
}

class NotaPage extends ConsumerWidget {
  const NotaPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notaProvider(id));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: JK.bg,
        surfaceTintColor: Colors.transparent,
        title: Text('Nota #$id', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(notaProvider(id))),
        data: (n) => _NotaIsi(n: n),
      ),
    );
  }
}

class _NotaIsi extends StatelessWidget {
  const _NotaIsi({required this.n});
  final Nota n;

  Future<void> _kirimWa(BuildContext context) async {
    final ok = n.waUrl != null && await launchUrl(Uri.parse(n.waUrl!), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) Toast.error(context, 'WhatsApp tidak bisa dibuka. Bagikan PDF nota lewat menu bagikan.');
  }

  Future<void> _bagikanPdf(BuildContext context) async {
    try {
      await Printing.sharePdf(bytes: await _IsiNota(n).pdf(), filename: 'nota-jaskita-${n.transaksi.id}.pdf');
    } catch (_) {
      if (context.mounted) Toast.error(context, 'Nota belum bisa dibagikan. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isi = _IsiNota(n);
    final hp = isHp(context);

    Widget baris(String k, String v, {int w = 0}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: const TextStyle(fontSize: 12.5, color: JK.muted)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: w > 0 ? 14 : 12.5, fontWeight: w > 0 ? FontWeight.w800 : FontWeight.w600, color: w == 2 ? JK.red : JK.text)),
            ),
          ]),
        );
    const putus = Padding(padding: EdgeInsets.symmetric(vertical: 10), child: _GarisPutus());

    final kertas = Container(
      width: 340,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: JK.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('JASKITA', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1)),
        Text(isi.judul, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
        const Text('Sewa jas pria dan wanita', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: JK.muted)),
        putus,
        for (final (k, v) in isi.info) baris(k, v),
        putus,
        const Text('Barang disewa', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 6),
        for (final b in n.transaksi.barang)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.nama, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              Text('${b.kode ?? '-'}, ukuran ${b.ukuran ?? '-'}', style: const TextStyle(fontSize: 12, color: JK.muted)),
            ]),
          ),
        putus,
        for (final (k, v, w) in isi.bayar) baris(k, v, w: w),
        putus,
        Text(isi.footer, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: JK.muted, height: 1.4)),
      ]),
    );

    final kirim = JkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Kirim nota', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Muted(n.transaksi.noHp == null ? 'Nomor WhatsApp penyewa belum diisi.' : 'Ke ${n.transaksi.namaPenyewa}, ${n.transaksi.noHp}'),
        const SizedBox(height: 14),
        const FieldLabel('Pesan WhatsApp'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(JK.radiusControl)),
          child: Text(n.pesan, style: const TextStyle(fontSize: 13.5, height: 1.45)),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
          onPressed: n.waUrl == null ? null : () => _kirimWa(context),
          icon: const Icon(Icons.chat_rounded),
          label: const Text('Kirim ke WhatsApp'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => _bagikanPdf(context), icon: const Icon(Icons.ios_share_rounded, size: 18), label: const Text('Bagikan PDF nota')),
        const SizedBox(height: 10),
        const OutlinedButton(onPressed: null, child: Text('Cetak ke printer (belum diatur)')),
        const SizedBox(height: 10),
        TextButton(onPressed: () => context.go('/kasir'), child: const Text('Selesai, catat sewa baru')),
      ]),
    );

    return ListView(padding: const EdgeInsets.all(20), children: [
      Center(
        child: hp
            ? Column(children: [kertas, const SizedBox(height: 16), kirim])
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  kertas,
                  const SizedBox(width: 20),
                  Expanded(child: kirim),
                ]),
              ),
      ),
    ]);
  }
}

class _GarisPutus extends StatelessWidget {
  const _GarisPutus();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) => Row(children: [
          for (var i = 0; i < c.maxWidth ~/ 7; i++)
            Container(width: 4, height: 1, margin: const EdgeInsets.only(right: 3), color: const Color(0xFF94A3B8)),
        ]),
      );
}
