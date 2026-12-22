import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'transaksi_aksi.dart';
import 'transaksi_data.dart';

class TransaksiPage extends ConsumerStatefulWidget {
  const TransaksiPage({super.key});
  @override
  ConsumerState<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends ConsumerState<TransaksiPage> {
  String? _status;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    final jumlah = ref.watch(jumlahTransaksiProvider).value ?? const {};
    final f = (status: _status, q: _q.trim());
    final async = ref.watch(transaksiListProvider(f));
    final pad = EdgeInsets.symmetric(horizontal: hp ? 16 : 28);

    final tabs = [
      (null, 'Semua', jumlah['semua']),
      ('booking', 'Booking', jumlah['booking']),
      ('berjalan', 'Berjalan', jumlah['berjalan']),
      ('terlambat', 'Terlambat', jumlah['terlambat']),
      ('selesai', 'Selesai', jumlah['selesai']),
    ];

    return SafeArea(
      left: false,
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          title: 'Transaksi',
          subtitle: (jumlah['kembali_hari_ini'] ?? 0) > 0 ? '${jumlah['kembali_hari_ini']} harus kembali hari ini' : tglPanjang(DateTime.now()),
          trailing: hp
              ? null
              : SizedBox(
                  width: 280,
                  height: 44,
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama, no HP, atau #nomor',
                      prefixIcon: Icon(Icons.search_rounded, size: 20, color: JK.muted),
                      fillColor: JK.card,
                    ),
                  ),
                ),
        ),
        if (hp)
          Padding(
            padding: pad.copyWith(bottom: 10),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Cari nama, no HP, atau #nomor',
                prefixIcon: Icon(Icons.search_rounded, size: 20, color: JK.muted),
                fillColor: JK.card,
              ),
            ),
          ),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, padding: pad, children: [
            for (final (v, l, n) in tabs)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChipJk(
                  label: n == null ? l : '$l  $n',
                  dark: true,
                  selected: _status == v,
                  onTap: () => setState(() => _status = v),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: async.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(transaksiListProvider(f))),
            data: (h) {
              if (h.items.isEmpty) {
                return EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: _q.isNotEmpty
                      ? 'Tidak ada transaksi yang cocok'
                      : switch (_status) {
                          'booking' => 'Belum ada booking',
                          'berjalan' => 'Belum ada sewa berjalan',
                          'terlambat' => 'Tidak ada yang terlambat',
                          'selesai' => 'Belum ada transaksi selesai',
                          _ => 'Belum ada transaksi',
                        },
                  body: _q.isNotEmpty ? 'Ubah kata pencarian atau pilih status lain.' : 'Catat sewa baru dari menu Kasir sewa saat penyewa datang.',
                  action: _q.isEmpty && _status != 'terlambat'
                      ? FilledButton(onPressed: () => context.go('/kasir'), child: const Text('Buka kasir sewa'))
                      : null,
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(jumlahTransaksiProvider);
                  ref.invalidate(transaksiListProvider(f));
                  await ref.read(transaksiListProvider(f).future);
                },
                child: hp
                    ? ListView.separated(
                        padding: pad.copyWith(bottom: 24),
                        itemCount: h.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => KartuTransaksi(t: h.items[i]),
                      )
                    : GridView.builder(
                        padding: pad.copyWith(bottom: 28),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 440,
                          mainAxisExtent: 236,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: h.items.length,
                        itemBuilder: (_, i) => KartuTransaksi(t: h.items[i]),
                      ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class KartuTransaksi extends ConsumerWidget {
  const KartuTransaksi({super.key, required this.t});
  final Transaksi t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terlambat = t.statusTampilan == 'terlambat';
    final String tanggal;
    if (t.booking) {
      tanggal = 'Ambil ${tglPendek(t.tanggalSewa)}, kembali ${tglPendek(t.tanggalKembali)}';
    } else if (t.selesai) {
      tanggal = 'Kembali ${tglPendek(t.tanggalKembaliAktual ?? t.tanggalKembali)}';
    } else {
      final sisaHari = t.tanggalKembali?.difference(hariIni()).inDays ?? 0;
      tanggal = terlambat
          ? 'Harus kembali ${tglPendek(t.tanggalKembali)}'
          : sisaHari == 0
              ? 'Harus kembali hari ini'
              : 'Kembali ${tglPendek(t.tanggalKembali)}, $sisaHari hari lagi';
    }

    return Pressable(
      semanticLabel: 'Transaksi ${t.id} ${t.namaPenyewa}',
      onTap: () => context.push('/transaksi/${t.id}'),
      child: JkCard(
        padding: const EdgeInsets.all(16),
        borderColor: terlambat ? const Color(0xFFFECACA) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: Text(t.namaPenyewa,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            Muted('#${t.id}'),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            StatusBadge(t.statusTampilan, terlambatHari: t.terlambatHari),
            const SizedBox(width: 8),
            Expanded(child: Text(tanggal, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: terlambat ? JK.red : JK.text2, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final b in t.barang.take(4))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: JK.input, borderRadius: BorderRadius.circular(8), border: Border.all(color: JK.border)),
                child: Text('${b.kode ?? '-'} ${b.ukuran ?? ''}'.trim(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            if (t.barang.length > 4) Muted('+${t.barang.length - 4} lagi', size: 12),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text(rupiah(t.harga), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            if (t.sisa > 0)
              Text('sisa ${rupiah(t.sisa)}', style: const TextStyle(color: JK.red, fontSize: 12, fontWeight: FontWeight.w700))
            else
              const Text('lunas', style: TextStyle(color: JK.green, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
          if (t.selesai) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: JK.green, side: const BorderSide(color: JK.green)),
                onPressed: () => batalkanPengembalian(context, ref, t),
                icon: const Icon(Icons.settings_backup_restore_rounded, size: 18),
                label: const Text('Batalkan pengembalian'),
              ),
            ),
          ],
          if (!t.selesai) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: t.booking
                  ? FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () => tandaiDiambil(context, ref, t),
                      child: const Text('Barang diambil'),
                    )
                  : FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: JK.amber, foregroundColor: JK.sidebar),
                      onPressed: () => terimaKembali(context, ref, t),
                      child: const Text('Terima barang kembali'),
                    ),
            ),
          ],
        ]),
      ),
    );
  }
}
