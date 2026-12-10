import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'dashboard_data.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});
  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String _periode = 'bulan_ini';

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    final ring = ref.watch(ringkasanProvider);
    final pad = hp ? 16.0 : 28.0;

    return SafeArea(
      left: false,
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pendapatanProvider(_periode));
          ref.invalidate(ringkasanProvider);
          await ref.read(ringkasanProvider.future);
        },
        child: ListView(padding: EdgeInsets.only(bottom: pad), children: [
          PageHeader(title: 'Dashboard', subtitle: tglPanjang(DateTime.now())),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: ring.when(
              skipLoadingOnReload: true,
              loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
              error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(ringkasanProvider)),
              data: (r) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Kpi(r: r),
                const SizedBox(height: 16),
                _KartuPendapatan(periode: _periode, onPeriode: (p) => setState(() => _periode = p)),
                const SizedBox(height: 16),
                _HarusKembali(list: r.harusKembali),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.r});
  final Ringkasan r;

  @override
  Widget build(BuildContext context) {
    final lewat = r.n('lewat_batas_kembali');
    final items = [
      ('Sedang disewa', '${r.n('sedang_disewa')} barang', lewat > 0 ? '$lewat lewat batas kembali' : 'Tidak ada yang terlambat', lewat > 0 ? JK.red : JK.muted, JK.amber),
      ('Kas masuk hari ini', rupiah(r.n('kas_hari_ini')), 'DP, pelunasan, dan denda', JK.muted, JK.green),
      ('Total transaksi', '${r.n('total_transaksi')}', '${r.n('booking_mendatang')} booking menunggu diambil', JK.muted, JK.blue),
      ('Total denda', rupiah(r.n('total_denda')), '${r.n('jumlah_denda')} denda tercatat', JK.muted, JK.red),
      ('Barang tersedia', '${r.n('barang_tersedia')} dari ${r.n('total_barang')}', 'Siap disewa sekarang', JK.muted, JK.green),
    ];
    return LayoutBuilder(builder: (context, c) {
      final kolom = c.maxWidth >= 880 ? 5 : (c.maxWidth >= 640 ? 3 : 2);
      final w = (c.maxWidth - 12 * (kolom - 1)) / kolom;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final (l, v, sub, subColor, aksen) in items)
          SizedBox(
            width: w,
            child: JkCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: aksen, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(child: Muted(l, size: 12.5)),
                ]),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                ),
                const SizedBox(height: 4),
                Text(sub, maxLines: 2, style: TextStyle(fontSize: 12, color: subColor, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// Grafik muncul tumbuh 600ms hanya sekali per sesi aplikasi.
bool _grafikPernahTampil = false;

class _KartuPendapatan extends ConsumerWidget {
  const _KartuPendapatan({required this.periode, required this.onPeriode});
  final String periode;
  final ValueChanged<String> onPeriode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pendapatanProvider(periode));
    final hp = isHp(context);
    final data = async.value;

    Widget angka(String l, int? v, Color c) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Muted(l, size: 12.5),
            const SizedBox(height: 4),
            AnimatedSwitcher(
              duration: Motion.fade(context, Motion.chart),
              switchInCurve: Motion.easeOut,
              switchOutCurve: Motion.easeOut,
              child: Text(v == null ? '-' : rupiah(v),
                  key: ValueKey('$l$v'), style: TextStyle(fontSize: hp ? 16 : 20, fontWeight: FontWeight.w800, color: c)),
            ),
          ]),
        );

    return JkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Text('Pendapatan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Segmented<String>(items: periodeDashboard, value: periode, onChanged: onPeriode),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          angka('Pendapatan bersih', data?.bersih, JK.text),
          angka('Kotor (sewa + denda)', data?.kotor, JK.green),
          if (!hp) angka('Pengeluaran', data?.pengeluaran, JK.red),
        ]),
        const SizedBox(height: 6),
        if (data != null)
          Text(
            data.tren == null ? (data.trenTeks ?? '') : '${data.tren! >= 0 ? 'Naik' : 'Turun'} ${data.tren!.abs()}% dibanding periode sebelumnya',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: data.tren == null ? JK.muted : (data.tren! >= 0 ? JK.green : JK.red)),
          ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: switch (async) {
            AsyncValue(value: final d?) => _Grafik(titik: d.grafik),
            AsyncError(:final error) => Center(child: Muted('$error')),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ]),
    );
  }
}

class _Grafik extends StatefulWidget {
  const _Grafik({required this.titik});
  final List<TitikGrafik> titik;
  @override
  State<_Grafik> createState() => _GrafikState();
}

class _GrafikState extends State<_Grafik> {
  late final bool _pertama = !_grafikPernahTampil;

  @override
  void initState() {
    super.initState();
    _grafikPernahTampil = true;
  }

  @override
  Widget build(BuildContext context) {
    final titik = widget.titik;
    final maks = titik.fold<int>(1, (m, t) => math.max(m, (t.total ?? 0).abs()));
    final rapat = titik.length > 14;
    final reduced = Motion.reduced(context);

    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final (i, t) in titik.indexed)
        Expanded(
          child: Tooltip(
            message: '${t.label}: ${t.total == null ? 'belum ada' : rupiah(t.total)}',
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: rapat ? 1.5 : 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    // Bisa diinterupsi: animasi meneruskan dari tinggi saat ini.
                    tween: Tween(begin: _pertama ? 0 : null, end: (t.total ?? 0).abs() / maks),
                    duration: reduced ? Duration.zero : (_pertama ? Motion.firstChart : Motion.chart),
                    curve: _pertama ? Motion.easeOut : Motion.easeInOut,
                    builder: (context, v, _) => Align(
                      alignment: Alignment.bottomCenter,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.diagonal3Values(1, math.max(v, t.total == null ? 0 : 0.015), 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: (t.total ?? 0) < 0 ? JK.red : (t.disorot ? JK.blue : const Color(0xFFBFDBFE)),
                            borderRadius: BorderRadius.circular(rapat ? 3 : 6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 16,
                  child: (!rapat || i % 5 == 0 || t.disorot)
                      ? FittedBox(
                          child: Text(t.label,
                              style: TextStyle(fontSize: 11, color: t.disorot ? JK.blue : JK.muted, fontWeight: t.disorot ? FontWeight.w800 : FontWeight.w500)),
                        )
                      : null,
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _HarusKembali extends StatelessWidget {
  const _HarusKembali({required this.list});
  final List<Transaksi> list;

  @override
  Widget build(BuildContext context) => JkCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(child: Text('Harus kembali', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            TextButton(onPressed: () => context.go('/transaksi'), child: const Text('Lihat semua transaksi')),
          ]),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Muted('Tidak ada barang yang jatuh tempo hari ini. Semua penyewa masih dalam masa sewa.', size: 14),
            )
          else
            for (final t in list)
              Pressable(
                onTap: () => context.push('/transaksi/${t.id}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: JK.border))),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${t.namaPenyewa}  #${t.id}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Muted(t.kodeBarang, size: 12.5),
                      ]),
                    ),
                    StatusBadge(t.statusTampilan, terlambatHari: t.terlambatHari),
                  ]),
                ),
              ),
        ]),
      );
}
