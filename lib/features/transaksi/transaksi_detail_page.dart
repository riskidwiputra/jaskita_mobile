import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/inputs.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/toast.dart';
import '../../core/widgets.dart';
import '../denda/denda_form_page.dart';
import '../kasir/kasir_data.dart';
import 'transaksi_aksi.dart';
import 'transaksi_data.dart';

class TransaksiDetailPage extends ConsumerWidget {
  const TransaksiDetailPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(transaksiDetailProvider(id));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: JK.bg,
        surfaceTintColor: Colors.transparent,
        title: Text('Transaksi #$id', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [
          if (async.value != null) ...[
            IconButton(
              tooltip: 'Ubah data transaksi',
              onPressed: () => showJkDialog(context, (_) => _DialogUbah(t: async.value!)),
              icon: const Icon(Icons.edit_rounded),
            ),
            IconButton(
              tooltip: 'Hapus transaksi',
              onPressed: () async {
                final t = async.value!;
                if (!await konfirmasi(context,
                    judul: 'Hapus transaksi #${t.id}?',
                    isi: t.berjalan
                        ? 'Barang ${t.kodeBarang} kembali tersedia. Transaksi masih bisa dipulihkan dari web oleh admin.'
                        : 'Transaksi ini hilang dari daftar. Masih bisa dipulihkan dari web oleh admin.',
                    aksi: 'Hapus transaksi')) {
                  return;
                }
                try {
                  final msg = await ref.read(transaksiRepoProvider).hapus(t.id);
                  if (!context.mounted) return;
                  Toast.success(context, msg);
                  context.pop();
                } catch (e) {
                  if (context.mounted) Toast.error(context, ApiException.from(e).message);
                }
              },
              icon: const Icon(Icons.delete_outline_rounded, color: JK.red),
            ),
          ],
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(transaksiDetailProvider(id))),
        data: (t) => _Isi(t: t),
      ),
    );
  }
}

class _Isi extends ConsumerWidget {
  const _Isi({required this.t});
  final Transaksi t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget baris(String l, String v, {Color? warna}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 150, child: Muted(l, size: 14)),
            Expanded(child: Text(v, style: TextStyle(fontWeight: FontWeight.w600, color: warna ?? JK.text))),
          ]),
        );

    final aksi = Wrap(spacing: 10, runSpacing: 10, children: [
      if (t.booking)
        FilledButton.icon(onPressed: () => tandaiDiambil(context, ref, t), icon: const Icon(Icons.shopping_bag_rounded), label: const Text('Barang diambil')),
      if (t.berjalan)
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: JK.amber, foregroundColor: JK.sidebar),
          onPressed: () => terimaKembali(context, ref, t),
          icon: const Icon(Icons.assignment_return_rounded),
          label: const Text('Terima barang kembali'),
        ),
      OutlinedButton.icon(onPressed: () => context.push('/nota/${t.id}'), icon: const Icon(Icons.receipt_rounded), label: const Text('Nota')),
      if (!t.booking)
        OutlinedButton.icon(
          onPressed: () => context.push('/denda-form', extra: DendaFormArgs(transaksiId: t.id)),
          icon: const Icon(Icons.gavel_rounded),
          label: const Text('Tambah denda'),
        ),
    ]);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(transaksiDetailProvider(t.id).future),
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(t.namaPenyewa, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
                StatusBadge(t.statusTampilan, terlambatHari: t.terlambatHari),
              ]),
              const SizedBox(height: 16),
              aksi,
              const SizedBox(height: 16),
              JkCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Penyewa', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  baris('No. WhatsApp', t.noHp ?? '-'),
                  baris('Jaminan', t.jaminan),
                  baris(t.booking ? 'Tanggal ambil' : 'Tanggal sewa', tglSedang(t.tanggalSewa)),
                  baris('Harus kembali', tglSedang(t.tanggalKembali), warna: t.terlambatHari > 0 ? JK.red : null),
                  if (t.tanggalKunci != null) baris('Barang dikunci mulai', tglSedang(t.tanggalKunci), warna: JK.purple),
                  if (t.tanggalKembaliAktual != null) baris('Dikembalikan', tglSedang(t.tanggalKembaliAktual), warna: JK.green),
                  if (t.keterangan != null && t.keterangan!.isNotEmpty) baris('Keterangan', t.keterangan!),
                ]),
              ),
              const SizedBox(height: 14),
              JkCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Barang (${t.barang.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  for (final b in t.barang)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        ItemIcon(b.type, size: 38),
                        const SizedBox(width: 12),
                        Text(b.kode ?? '-', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(width: 8),
                        UkuranBadge(b.ukuran),
                        const SizedBox(width: 12),
                        Expanded(child: Muted(b.nama)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              JkCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Pembayaran', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  baris('Harga sewa', rupiah(t.harga)),
                  for (final p in t.pembayaran)
                    baris(
                      '${switch (p.jenis) { 'dp' => 'DP', 'pelunasan' => 'Pelunasan', _ => 'Lunas' }} ${p.dibayarPada == null ? '' : tglPendek(p.dibayarPada)}',
                      '${rupiah(p.jumlah)}${p.metode == null ? '' : ', ${p.metode == 'tunai' ? 'tunai' : 'transfer'}'}',
                      warna: JK.green,
                    ),
                  baris('Sisa', t.sisa > 0 ? rupiah(t.sisa) : 'Lunas', warna: t.sisa > 0 ? JK.red : JK.green),
                ]),
              ),
              if (t.denda.isNotEmpty) ...[
                const SizedBox(height: 14),
                JkCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Denda ${rupiah(t.totalDenda)}', style: const TextStyle(fontWeight: FontWeight.w800, color: JK.red)),
                    const SizedBox(height: 8),
                    for (final d in t.denda) baris(tglSedang(d.tanggal), '${rupiah(d.jumlah)}${d.alasan == null ? '' : ', ${d.alasan}'}'),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Ubah data penyewa, tanggal, dan harga. Barang diganti dari web.
class _DialogUbah extends ConsumerStatefulWidget {
  const _DialogUbah({required this.t});
  final Transaksi t;
  @override
  ConsumerState<_DialogUbah> createState() => _DialogUbahState();
}

class _DialogUbahState extends ConsumerState<_DialogUbah> {
  late String _nama = widget.t.namaPenyewa, _hp = widget.t.noHp ?? '', _ket = widget.t.keterangan ?? '';
  late String _jaminan = pilihanJaminan.contains(widget.t.jaminan) ? widget.t.jaminan : 'Lainnya';
  late String _jaminanLain = pilihanJaminan.contains(widget.t.jaminan) ? '' : widget.t.jaminan;
  late int _harga = widget.t.harga;
  late DateTime _mulai = widget.t.tanggalSewa ?? hariIni(), _kembali = widget.t.tanggalKembali ?? hariIni();
  Map<String, String> _err = {};
  bool _loading = false;

  Future<void> _simpan() async {
    setState(() => _loading = true);
    try {
      final (_, msg) = await ref.read(transaksiRepoProvider).ubah(widget.t.id, {
        'nama_penyewa_manual': _nama.trim(),
        'no_hp_manual': _hp.trim().isEmpty ? null : _hp.trim(),
        'jenis_jaminan': _jaminan == 'Lainnya' ? _jaminanLain.trim() : _jaminan,
        'tanggal_sewa': isoTanggal(_mulai),
        'tanggal_kembali_rencana': isoTanggal(_kembali),
        'harga_sewa': _harga,
        'keterangan': _ket.trim().isEmpty ? null : _ket.trim(),
      });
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
  Widget build(BuildContext context) => JkDialog(
        title: 'Ubah transaksi #${widget.t.id}',
        width: 520,
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(onPressed: _loading ? null : _simpan, child: const Text('Simpan perubahan')),
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JkField(label: 'Nama penyewa', wajib: true, initial: _nama, error: _err['nama_penyewa_manual'], onChanged: (v) => _nama = v),
          const SizedBox(height: 12),
          JkField(label: 'No. WhatsApp', initial: _hp, keyboard: TextInputType.phone, onChanged: (v) => _hp = v),
          const SizedBox(height: 12),
          const FieldLabel('Jaminan', wajib: true),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final j in pilihanJaminan) ChoiceChipJk(label: j, selected: _jaminan == j, onTap: () => setState(() => _jaminan = j)),
          ]),
          if (_jaminan == 'Lainnya') ...[
            const SizedBox(height: 10),
            TextFormField(
              initialValue: _jaminanLain,
              onChanged: (v) => _jaminanLain = v,
              decoration: InputDecoration(hintText: 'Jenis jaminan', errorText: _err['jenis_jaminan']),
            ),
          ],
          const SizedBox(height: 12),
          const FieldLabel('Tanggal', wajib: true),
          OutlinedButton.icon(
            onPressed: () async {
              final r = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: hariIni().add(const Duration(days: 365)),
                initialDateRange: DateTimeRange(start: _mulai, end: _kembali),
                saveText: 'Pakai tanggal',
              );
              if (r != null) {
                setState(() {
                  _mulai = r.start;
                  _kembali = r.end;
                });
              }
            },
            icon: const Icon(Icons.event_rounded, size: 18),
            label: Text('${tglSedang(_mulai)} – ${tglSedang(_kembali)}'),
          ),
          if (_err['tanggal_kembali_rencana'] ?? _err['barang_ids'] case final e?)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(e, style: const TextStyle(color: JK.red, fontSize: 12))),
          const SizedBox(height: 12),
          JkField(label: 'Harga sewa', wajib: true, rupiah: true, initial: ribuan(_harga), error: _err['harga_sewa'], onChanged: (v) => _harga = angka(v)),
          const SizedBox(height: 12),
          JkField(label: 'Keterangan', initial: _ket, maxLines: 2, onChanged: (v) => _ket = v),
        ]),
      );
}
