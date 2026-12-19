import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../kasir/kasir_data.dart';

/// Filter katalog untuk mengganti barang di transaksi yang sudah tercatat.
/// `transaksiId` dikirim agar barang milik transaksi itu sendiri tidak ikut terkunci.
typedef FilterGanti = ({int transaksiId, DateTime mulai, DateTime kembali, bool booking, String? type, String q});

final katalogGantiProvider = FutureProvider.autoDispose.family<List<KatalogItem>, FilterGanti>((ref, f) async {
  final r = await ref.watch(apiProvider).get('/kasir/katalog', {
    'mulai': isoTanggal(f.mulai),
    'kembali': isoTanggal(f.kembali),
    'jenis': f.booking ? 'booking' : 'sewa',
    'type': f.type,
    'q': f.q,
    'kecuali_transaksi': f.transaksiId,
  });
  return [for (final x in r['data'] as List) KatalogItem.fromJson((x as Map).cast())];
});

/// Barang yang dipilih di dialog ubah transaksi.
class PilihanBarang {
  const PilihanBarang(this.id, this.kode, this.nama, this.type, this.ukuran);
  PilihanBarang.dariSewa(BarangSewa b) : this(b.id, b.kode ?? '-', b.nama, b.type, b.ukuran);
  PilihanBarang.dariKatalog(KatalogItem k) : this(k.id, k.kode, k.nama, k.type, k.ukuran);
  final int id;
  final String kode, nama;
  final String? type, ukuran;
}

/// Dialog memilih barang pengganti. Mengembalikan barang yang dipilih, atau null bila batal.
Future<PilihanBarang?> pilihBarangPengganti(
  BuildContext context, {
  required int transaksiId,
  required DateTime mulai,
  required DateTime kembali,
  required bool booking,
  required Set<int> sudahDipilih,
}) =>
    showJkDialog<PilihanBarang>(
      context,
      (_) => _DialogPilihBarang(
        transaksiId: transaksiId,
        mulai: mulai,
        kembali: kembali,
        booking: booking,
        sudahDipilih: sudahDipilih,
      ),
    );

class _DialogPilihBarang extends ConsumerStatefulWidget {
  const _DialogPilihBarang({
    required this.transaksiId,
    required this.mulai,
    required this.kembali,
    required this.booking,
    required this.sudahDipilih,
  });
  final int transaksiId;
  final DateTime mulai, kembali;
  final bool booking;
  final Set<int> sudahDipilih;

  @override
  ConsumerState<_DialogPilihBarang> createState() => _DialogPilihBarangState();
}

class _DialogPilihBarangState extends ConsumerState<_DialogPilihBarang> {
  String? _type;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final f = (
      transaksiId: widget.transaksiId,
      mulai: widget.mulai,
      kembali: widget.kembali,
      booking: widget.booking,
      type: _type,
      q: _q.trim(),
    );
    final async = ref.watch(katalogGantiProvider(f));

    return JkDialog(
      title: 'Pilih barang pengganti',
      width: 560,
      actions: [OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Muted('Barang untuk ${tglSedang(widget.mulai)} – ${tglSedang(widget.kembali)}'),
        const SizedBox(height: 10),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Cari kode atau nama barang', prefixIcon: Icon(Icons.search_rounded)),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChipJk(label: 'Semua', selected: _type == null, onTap: () => setState(() => _type = null)),
          for (final t in tipeBarang) ChoiceChipJk(label: t, selected: _type == t, onTap: () => setState(() => _type = t)),
        ]),
        const SizedBox(height: 12),
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(12),
            child: Text(ApiException.from(e).message, style: const TextStyle(color: JK.red)),
          ),
          data: (items) {
            final daftar = items.where((k) => !widget.sudahDipilih.contains(k.id)).toList();
            if (daftar.isEmpty) {
              return const Padding(padding: EdgeInsets.all(20), child: Center(child: Muted('Barang tidak ditemukan.')));
            }
            return Column(children: [
              for (final k in daftar)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Pressable(
                    onTap: k.terkunci ? null : () => Navigator.pop(context, PilihanBarang.dariKatalog(k)),
                    semanticLabel: 'Pilih ${k.kode}',
                    child: Opacity(
                      opacity: k.terkunci ? 0.5 : 1,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: JK.input,
                          borderRadius: BorderRadius.circular(JK.radiusControl),
                          border: Border.all(color: JK.border),
                        ),
                        child: Row(children: [
                          ItemIcon(k.type, size: 36),
                          const SizedBox(width: 10),
                          Text(k.kode, style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(width: 8),
                          UkuranBadge(k.ukuran),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(k.nama, maxLines: 1, overflow: TextOverflow.ellipsis),
                              if (k.terkunci && k.alasan != null)
                                Text(k.alasan!, style: const TextStyle(fontSize: 12, color: JK.red)),
                            ]),
                          ),
                          if (!k.terkunci) const Icon(Icons.add_circle_outline_rounded, color: JK.blue),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
