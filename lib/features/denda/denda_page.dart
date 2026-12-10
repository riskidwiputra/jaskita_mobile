import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'denda_data.dart';
import 'denda_form_page.dart';

class DendaPage extends ConsumerStatefulWidget {
  const DendaPage({super.key});
  @override
  ConsumerState<DendaPage> createState() => _DendaPageState();
}

class _DendaPageState extends ConsumerState<DendaPage> {
  String _q = '', _sort = 'terbaru';

  /// Tablet: isi panel kanan. null = form tambah baru.
  DendaItem? _pilih;
  int _versi = 0;

  void _buka(DendaItem? d) {
    if (isHp(context) || ukuranLayar(context) == Ukuran.ringkas) {
      context.push('/denda-form', extra: DendaFormArgs(denda: d));
    } else {
      setState(() {
        _pilih = d;
        _versi++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    final lebar = ukuranLayar(context) == Ukuran.lebar;
    final f = (q: _q.trim(), sort: _sort);
    final async = ref.watch(dendaListProvider(f));
    final ring = (async.value?.extra['ringkasan'] as Map?)?.cast<String, dynamic>();
    final pad = EdgeInsets.symmetric(horizontal: hp ? 16 : 28);

    final daftar = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHeader(
        title: 'Denda',
        subtitle: ring == null ? null : '${ring['jumlah']} denda, total ${rupiah(ring['total_nilai'] as num)}',
        trailing: lebar
            ? null
            : IconButton.filled(tooltip: 'Tambah denda', onPressed: () => _buka(null), icon: const Icon(Icons.add_rounded)),
      ),
      Padding(
        padding: pad,
        child: Row(children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(
                  hintText: 'Cari penyewa, alasan, atau #nomor',
                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: JK.muted),
                  fillColor: JK.card,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Segmented<String>(items: const [('terbaru', 'Terbaru'), ('jumlah', 'Terbesar')], value: _sort, onChanged: (v) => setState(() => _sort = v)),
        ]),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: async.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(dendaListProvider(f))),
          data: (h) => h.items.isEmpty
              ? EmptyState(
                  icon: Icons.gavel_rounded,
                  title: _q.isEmpty ? 'Belum ada denda' : 'Tidak ada denda yang cocok',
                  body: _q.isEmpty ? 'Denda dicatat saat menerima barang kembali, atau tambahkan di sini.' : 'Ubah kata pencarian.',
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(dendaListProvider(f).future),
                  child: ListView.separated(
                    padding: pad.copyWith(bottom: 24),
                    itemCount: h.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final d = h.items[i];
                      final aktif = lebar && _pilih?.id == d.id;
                      return Pressable(
                        onTap: () => _buka(d),
                        semanticLabel: 'Denda ${d.namaPenyewa}',
                        child: JkCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: aktif ? JK.blue : null,
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${d.namaPenyewa ?? '-'}  #${d.transaksiId}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Muted('${d.alasan ?? 'Tanpa alasan'}, ${tglSedang(d.tanggal)}', size: 12.5),
                              ]),
                            ),
                            Text(rupiah(d.jumlah), style: const TextStyle(fontWeight: FontWeight.w800, color: JK.red)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    ]);

    if (!lebar) return SafeArea(left: false, bottom: false, child: daftar);

    final reduced = Motion.reduced(context);
    return SafeArea(
      left: false,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: daftar),
        Container(
          width: 380,
          decoration: const BoxDecoration(color: JK.card, border: Border(left: BorderSide(color: JK.border))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
              child: Row(children: [
                Expanded(child: Text(_pilih == null ? 'Tambah denda' : 'Ubah denda', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                if (_pilih != null) TextButton(onPressed: () => _buka(null), child: const Text('Tambah baru')),
              ]),
            ),
            const Divider(),
            Expanded(
              // Ganti isi panel: crossfade 240ms easeOut + geser 8px dari kanan.
              child: AnimatedSwitcher(
                duration: Motion.fade(context, Motion.panel),
                switchInCurve: Motion.easeOut,
                switchOutCurve: Motion.easeOut,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: reduced
                      ? c
                      : SlideTransition(position: Tween(begin: const Offset(0.02, 0), end: Offset.zero).animate(a), child: c),
                ),
                child: DendaForm(
                  key: ValueKey('${_pilih?.id}-$_versi'),
                  denda: _pilih,
                  onSelesai: () => _buka(null),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
