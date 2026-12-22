import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/inputs.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/toast.dart';
import '../../core/widgets.dart';
import 'transaksi_data.dart';
import 'transaksi_konfirmasi.dart';

/// Dialog "Terima barang kembali": sisa tagihan dilunasi, denda opsional.
Future<void> terimaKembali(BuildContext context, WidgetRef ref, Transaksi t) => showJkDialog(context, (_) => _DialogKembali(t: t));

class _DialogKembali extends ConsumerStatefulWidget {
  const _DialogKembali({required this.t});
  final Transaksi t;
  @override
  ConsumerState<_DialogKembali> createState() => _DialogKembaliState();
}

class _DialogKembaliState extends ConsumerState<_DialogKembali> {
  late bool _denda = widget.t.terlambatHari > 0;
  int _jumlah = 0;
  late final _alasan = TextEditingController(text: widget.t.terlambatHari > 0 ? 'Terlambat ${widget.t.terlambatHari} hari' : '');
  String _metode = 'tunai';
  bool _loading = false;
  Map<String, String> _err = {};

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_denda && _jumlah <= 0) {
      setState(() => _err = {'denda_jumlah': 'Isi jumlah denda, atau matikan pilihan denda.'});
      return;
    }
    final t = widget.t;
    final yakin = await konfirmasiAksi(
      context,
      nada: NadaAksi.kembali,
      judul: 'Barang benar sudah kembali?',
      pesan: 'Transaksi #${t.id} akan ditandai Selesai dan barangnya kembali tersedia untuk disewa.',
      aksi: 'Ya, terima barang',
      ringkasan: [
        ('Penyewa', t.namaPenyewa),
        ('Barang', t.kodeBarang),
        (
          'Harus kembali',
          t.terlambatHari > 0 ? '${tglSedang(t.tanggalKembali)} (telat ${t.terlambatHari} hari)' : tglSedang(t.tanggalKembali),
        ),
        if (t.sisa > 0) ('Sisa dilunasi', '${rupiah(t.sisa)}, ${_metode == 'tunai' ? 'tunai' : 'transfer'}'),
        if (_denda) ('Denda', rupiah(_jumlah)),
      ],
      catatan: 'Tertekan tidak sengaja? Transaksi selesai masih bisa dibatalkan dari detail transaksi.',
      centang: 'Barang sudah saya terima dan cek kondisinya',
    );
    if (!yakin || !mounted) return;
    setState(() => _loading = true);
    try {
      final msg = await ref
          .read(transaksiRepoProvider)
          .kembalikan(
            widget.t.id,
            dendaJumlah: _denda ? _jumlah : null,
            dendaAlasan: _denda ? _alasan.text.trim() : null,
            metode: widget.t.sisa > 0 ? _metode : null,
          );
      if (!mounted) return;
      Navigator.pop(context);
      Toast.success(context, msg);
    } catch (e) {
      final ex = ApiException.from(e);
      if (!mounted) return;
      setState(() {
        _err = ex.fields;
        _loading = false;
      });
      Toast.error(context, ex.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return JkDialog(
      title: 'Terima barang kembali #${t.id}',
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: JK.amber, foregroundColor: JK.sidebar),
          onPressed: _loading ? null : _kirim,
          child: const Text('Terima barang kembali'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${t.namaPenyewa}, ${t.kodeBarang}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Muted(
            t.terlambatHari > 0
                ? 'Harus kembali ${tglSedang(t.tanggalKembali)}, terlambat ${t.terlambatHari} hari.'
                : 'Harus kembali ${tglSedang(t.tanggalKembali)}.',
          ),
          const SizedBox(height: 14),
          if (t.sisa > 0) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: JK.redSoft, borderRadius: BorderRadius.circular(JK.radiusControl)),
              child: Text(
                'Sisa ${rupiah(t.sisa)} dicatat lunas saat barang diterima.',
                style: const TextStyle(color: JK.red, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
            const FieldLabel('Sisa dibayar dengan'),
            Row(
              children: [
                Expanded(
                  child: ChoiceChipJk(label: 'Tunai', selected: _metode == 'tunai', onTap: () => setState(() => _metode = 'tunai')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChipJk(
                    label: 'Transfer',
                    selected: _metode == 'transfer',
                    onTap: () => setState(() => _metode = 'transfer'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _denda,
              onChanged: (v) => setState(() => _denda = v),
              title: const Text('Catat denda', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: const Muted('Untuk keterlambatan, noda, atau kerusakan.'),
            ),
          ),
          if (_denda) ...[
            const SizedBox(height: 8),
            JkField(label: 'Jumlah denda', wajib: true, rupiah: true, error: _err['denda_jumlah'], onChanged: (v) => _jumlah = angka(v)),
            const SizedBox(height: 10),
            JkField(label: 'Alasan', controller: _alasan),
          ],
        ],
      ),
    );
  }
}

/// Dialog "Barang diambil" untuk booking: status jadi berjalan, sisa bisa dilunasi sekarang.
Future<void> tandaiDiambil(BuildContext context, WidgetRef ref, Transaksi t) => showJkDialog(context, (_) => _DialogAmbil(t: t));

class _DialogAmbil extends ConsumerStatefulWidget {
  const _DialogAmbil({required this.t});
  final Transaksi t;
  @override
  ConsumerState<_DialogAmbil> createState() => _DialogAmbilState();
}

class _DialogAmbilState extends ConsumerState<_DialogAmbil> {
  bool _lunasi = true, _loading = false;
  String _metode = 'tunai';

  Future<void> _kirim() async {
    final t = widget.t;
    final lunasi = t.sisa > 0 && _lunasi;
    final yakin = await konfirmasiAksi(
      context,
      nada: NadaAksi.ambil,
      judul: 'Barang diambil sekarang?',
      pesan: 'Booking #${t.id} jadi Berjalan dan barangnya ditandai disewa mulai hari ini.',
      aksi: 'Ya, barang diambil',
      ringkasan: [
        ('Penyewa', t.namaPenyewa),
        ('Barang', t.kodeBarang),
        ('Harus kembali', tglSedang(t.tanggalKembali)),
        if (t.sisa > 0) ('Sisa', lunasi ? '${rupiah(t.sisa)} dibayar sekarang' : '${rupiah(t.sisa)} dibayar nanti'),
      ],
    );
    if (!yakin || !mounted) return;
    setState(() => _loading = true);
    try {
      final msg = await ref.read(transaksiRepoProvider).ambil(widget.t.id, lunasiSisa: widget.t.sisa > 0 && _lunasi, metode: _metode);
      if (!mounted) return;
      Navigator.pop(context);
      Toast.success(context, msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      Toast.error(context, ApiException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final telat = t.tanggalSewa != null && hariIni().isBefore(t.tanggalSewa!);
    return JkDialog(
      title: 'Barang diambil #${t.id}',
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _loading ? null : _kirim, child: const Text('Barang diambil')),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${t.namaPenyewa}, ${t.kodeBarang}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Muted(
            telat
                ? 'Jadwal ambil ${tglSedang(t.tanggalSewa)}, tapi diambil hari ini. Tanggal sewa diganti ke hari ini.'
                : 'Status jadi Berjalan, harus kembali ${tglSedang(t.tanggalKembali)}.',
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(child: Muted('DP sudah dibayar')),
              Text(
                rupiah(t.dibayar),
                style: const TextStyle(fontWeight: FontWeight.w800, color: JK.green),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(child: Muted('Sisa')),
              Text(
                rupiah(t.sisa),
                style: const TextStyle(fontWeight: FontWeight.w800, color: JK.red),
              ),
            ],
          ),
          if (t.sisa > 0) ...[
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _lunasi,
                onChanged: (v) => setState(() => _lunasi = v),
                title: const Text('Sisa dibayar sekarang', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: const Muted('Matikan jika sisa dibayar saat barang kembali.'),
              ),
            ),
            if (_lunasi)
              Row(
                children: [
                  Expanded(
                    child: ChoiceChipJk(label: 'Tunai', selected: _metode == 'tunai', onTap: () => setState(() => _metode = 'tunai')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChipJk(
                      label: 'Transfer',
                      selected: _metode == 'transfer',
                      onTap: () => setState(() => _metode = 'transfer'),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// Dialog "Batalkan pengembalian" untuk transaksi selesai yang tertekan tidak sengaja.
Future<void> batalkanPengembalian(BuildContext context, WidgetRef ref, Transaksi t) =>
    showJkDialog(context, (_) => _DialogBatalKembali(t: t));

class _DialogBatalKembali extends ConsumerStatefulWidget {
  const _DialogBatalKembali({required this.t});
  final Transaksi t;
  @override
  ConsumerState<_DialogBatalKembali> createState() => _DialogBatalKembaliState();
}

class _DialogBatalKembaliState extends ConsumerState<_DialogBatalKembali> {
  bool _loading = false, _batalLunas = true, _hapusDenda = true;

  bool _hariKembali(DateTime? d) {
    final k = widget.t.tanggalKembaliAktual;
    return d != null && k != null && d.year == k.year && d.month == k.month && d.day == k.day;
  }

  /// Pelunasan dan denda yang tercatat di hari barang diterima kembali.
  int get _pelunasan =>
      widget.t.pembayaran.where((p) => p.jenis == 'pelunasan' && _hariKembali(p.dibayarPada)).fold(0, (a, p) => a + p.jumlah);
  int get _denda => widget.t.denda.where((d) => _hariKembali(d.tanggal)).fold(0, (a, d) => a + d.jumlah);

  Future<void> _kirim() async {
    final t = widget.t;
    final batalLunas = _pelunasan > 0 && _batalLunas;
    final hapusDenda = _denda > 0 && _hapusDenda;
    final yakin = await konfirmasiAksi(
      context,
      nada: NadaAksi.batal,
      judul: 'Kembalikan ke Berjalan?',
      pesan: 'Transaksi #${t.id} batal selesai. Barangnya ditandai disewa lagi sampai benar-benar dikembalikan.',
      aksi: 'Ya, jadikan Berjalan',
      ringkasan: [
        ('Penyewa', t.namaPenyewa),
        ('Barang', t.kodeBarang),
        ('Harus kembali', tglSedang(t.tanggalKembali)),
        if (_pelunasan > 0) ('Pelunasan', batalLunas ? '${rupiah(_pelunasan)} dibatalkan' : '${rupiah(_pelunasan)} tetap tercatat'),
        if (_denda > 0) ('Denda', hapusDenda ? '${rupiah(_denda)} dihapus' : '${rupiah(_denda)} tetap tercatat'),
      ],
      centang: 'Barang memang belum dikembalikan penyewa',
    );
    if (!yakin || !mounted) return;
    setState(() => _loading = true);
    try {
      final msg = await ref.read(transaksiRepoProvider).batalKembali(t.id, batalkanPelunasan: batalLunas, hapusDenda: hapusDenda);
      if (!mounted) return;
      Navigator.pop(context);
      Toast.success(context, msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      Toast.error(context, ApiException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return JkDialog(
      title: 'Batalkan pengembalian #${t.id}',
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: JK.green),
          onPressed: _loading ? null : _kirim,
          child: const Text('Jadikan Berjalan'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${t.namaPenyewa}, ${t.kodeBarang}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Muted(
            'Diterima kembali ${tglSedang(t.tanggalKembaliAktual)}. Pakai ini bila tombol "Terima barang kembali" '
            'tertekan tidak sengaja.',
          ),
          if (_pelunasan > 0)
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _batalLunas,
                onChanged: (v) => setState(() => _batalLunas = v),
                title: Text('Batalkan pelunasan ${rupiah(_pelunasan)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: const Muted('Matikan bila sisa sewa memang sudah dibayar.'),
              ),
            ),
          if (_denda > 0)
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _hapusDenda,
                onChanged: (v) => setState(() => _hapusDenda = v),
                title: Text('Hapus denda ${rupiah(_denda)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: const Muted('Denda yang dicatat saat barang diterima.'),
              ),
            ),
        ],
      ),
    );
  }
}
