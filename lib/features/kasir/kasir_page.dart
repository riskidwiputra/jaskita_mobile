import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/inputs.dart';
import '../../core/models.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/toast.dart';
import '../../core/widgets.dart';
import '../dashboard/dashboard_data.dart';
import '../transaksi/transaksi_data.dart';
import 'kasir_data.dart';

class KasirPage extends ConsumerWidget {
  const KasirPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hp = isHp(context);
    final kas = ref.watch(ringkasanProvider).value?.n('kas_hari_ini');

    final katalog = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHeader(
        title: 'Kasir sewa',
        subtitle: tglPanjang(DateTime.now()),
        trailing: kas == null || hp
            ? null
            : JkCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Muted('Kas masuk hari ini', size: 12),
                  Text(rupiah(kas), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: JK.green)),
                ]),
              ),
      ),
      const _Toolbar(),
      const Expanded(child: _Grid()),
    ]);

    if (!hp) {
      return SafeArea(
        left: false,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: katalog),
          Container(
            width: ukuranLayar(context) == Ukuran.lebar ? 400 : 360,
            decoration: const BoxDecoration(color: JK.card, border: Border(left: BorderSide(color: JK.border))),
            child: const KasirRingkasan(),
          ),
        ]),
      );
    }

    return SafeArea(
      bottom: false,
      child: Stack(children: [
        Positioned.fill(child: katalog),
        const Positioned(left: 12, right: 12, bottom: 12, child: _BarKeranjang()),
      ]),
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(kasirProvider);
    final k = ref.read(kasirProvider.notifier);
    final hp = isHp(context);
    final pad = EdgeInsets.symmetric(horizontal: hp ? 16 : 28);

    final tanggal = Pressable(
      semanticLabel: 'Ubah tanggal',
      onTap: () async {
        final first = s.booking ? hariIni().add(const Duration(days: 1)) : hariIni().subtract(const Duration(days: 30));
        final r = await showDateRangePicker(
          context: context,
          firstDate: first,
          lastDate: hariIni().add(const Duration(days: 365)),
          initialDateRange: DateTimeRange(start: s.mulai.isBefore(first) ? first : s.mulai, end: s.kembali),
          helpText: s.booking ? 'Tanggal ambil dan kembali' : 'Tanggal sewa dan kembali',
          saveText: 'Pakai tanggal',
        );
        if (r != null) k.setTanggal(r.start, r.end);
      },
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: JK.card, borderRadius: BorderRadius.circular(JK.radiusControl), border: Border.all(color: JK.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.event_rounded, size: 18, color: JK.muted),
          const SizedBox(width: 8),
          Text('${tglPendek(s.mulai)} – ${tglPendek(s.kembali)}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(width: 6),
          Muted('(${s.lama} hari)'),
        ]),
      ),
    );

    final cari = SizedBox(
      height: 44,
      width: hp ? null : 260,
      child: TextField(
        onChanged: (v) => k.set((s) => s.copyWith(q: v)),
        decoration: const InputDecoration(
          hintText: 'Cari nama atau kode barang',
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: JK.muted),
          fillColor: JK.card,
        ),
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: pad,
        child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Segmented<bool>(
            items: const [(false, 'Sewa sekarang'), (true, 'Booking')],
            value: s.booking,
            onChanged: k.setBooking,
          ),
          tanggal,
          if (!hp) cari,
        ]),
      ),
      if (hp) Padding(padding: pad.copyWith(top: 10), child: cari),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, padding: pad, children: [
          for (final t in [null, ...tipeBarang])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChipJk(
                label: t ?? 'Semua',
                dark: true,
                selected: s.type == t,
                onTap: () => k.set((s) => s.copyWith(type: t)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
    ]);
  }
}

class _Grid extends ConsumerWidget {
  const _Grid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(kasirProvider);
    final f = (mulai: s.mulai, kembali: s.kembali, booking: s.booking, type: s.type, q: s.q.trim());
    final async = ref.watch(katalogProvider(f));
    final hp = isHp(context);
    final pad = EdgeInsets.fromLTRB(hp ? 16 : 28, 0, hp ? 16 : 28, hp ? 96 : 28);

    return async.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(katalogProvider(f))),
      data: (kat) {
        if (kat.items.isEmpty) {
          return EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Tidak ada barang yang cocok',
            body: s.q.isEmpty ? 'Belum ada barang untuk type ini. Tambahkan dari menu Barang.' : 'Ubah kata pencarian atau pilih type lain.',
          );
        }
        final rentang = '${tglPendek(s.mulai)} – ${tglPendek(s.kembali)}';
        return RefreshIndicator(
          onRefresh: () => ref.refresh(katalogProvider(f).future),
          child: CustomScrollView(slivers: [
            SliverPadding(
              padding: pad.copyWith(bottom: 10),
              sliver: SliverToBoxAdapter(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: '${kat.bisaDipilih} barang bisa dipilih untuk $rentang',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: JK.text)),
                    if (s.booking && kat.tanggalKunci != null)
                      TextSpan(text: '. Barang dikunci mulai ${tglPendek(kat.tanggalKunci)}.'),
                  ]),
                  style: const TextStyle(fontSize: 13, color: JK.muted),
                ),
              ),
            ),
            SliverPadding(
              padding: pad,
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: hp ? 200 : 210,
                  mainAxisExtent: 132,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _KartuKatalog(item: kat.items[i]),
                  childCount: kat.items.length,
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _KartuKatalog extends ConsumerWidget {
  const _KartuKatalog({required this.item});
  final KatalogItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dipilih = ref.watch(kasirProvider.select((s) => s.dipilih(item.id)));
    final terkunci = item.terkunci && !dipilih;

    Widget isi = AnimatedContainer(
      duration: Motion.small,
      curve: Motion.easeColor,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dipilih ? const Color(0xFFEFF6FF) : (terkunci ? const Color(0xFFFEFCE8) : JK.card),
        borderRadius: BorderRadius.circular(JK.radiusCard),
        border: Border.all(color: dipilih ? JK.blue : (terkunci ? Colors.transparent : JK.border), width: dipilih ? 2 : 1),
      ),
      child: Opacity(
        opacity: terkunci ? 0.75 : 1,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ItemIcon(item.type, size: 36),
            const Spacer(),
            AnimatedSwitcher(
              duration: Motion.fade(context, Motion.small),
              switchInCurve: Motion.easeOut,
              switchOutCurve: Motion.easeOut,
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(a), child: c),
              ),
              child: dipilih
                  ? Container(
                      key: const ValueKey('c'),
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(color: JK.blue, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                    )
                  : terkunci
                      ? const Icon(Icons.lock_rounded, key: ValueKey('l'), size: 18, color: Color(0xFFA16207))
                      : const SizedBox(key: ValueKey('n'), width: 26, height: 26),
            ),
          ]),
          const Spacer(),
          Row(children: [
            Text(item.kode, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
            const SizedBox(width: 8),
            UkuranBadge(item.ukuran),
          ]),
          const SizedBox(height: 2),
          Text(
            terkunci ? (item.alasan ?? 'Tidak tersedia') : item.nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12.5,
                color: terkunci ? const Color(0xFFA16207) : JK.muted,
                fontWeight: terkunci ? FontWeight.w600 : FontWeight.w500),
          ),
        ]),
      ),
    );

    if (terkunci) isi = DashedBorder(child: isi);

    return Pressable(
      semanticLabel: '${item.kode} ukuran ${item.ukuran ?? '-'}${terkunci ? ', ${item.alasan}' : ''}',
      onTap: terkunci
          ? () => Toast.error(context, '${item.kode} tidak bisa dipilih. ${item.alasan ?? ''}')
          : () => ref.read(kasirProvider.notifier).toggle(item),
      child: isi,
    );
  }
}

/// HP: bar keranjang mengambang. Berdenyut kecil saat jumlah berubah.
class _BarKeranjang extends ConsumerWidget {
  const _BarKeranjang();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(kasirProvider);
    final n = s.keranjang.length;
    if (n == 0) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(n),
      tween: Tween(begin: Motion.reduced(context) ? 1 : 0.94, end: 1),
      duration: Motion.small,
      curve: Motion.easeOut,
      builder: (c, v, child) => Transform.scale(scale: v, child: child),
      child: Pressable(
        semanticLabel: 'Buka ringkasan dan bayar',
        onTap: () => bukaRingkasanHp(context),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: JK.sidebar, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: JK.blue, shape: BoxShape.circle),
              child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(s.keranjang.map((k) => k.kode).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            Text(s.booking ? 'Lanjut booking' : 'Lanjut bayar',
                style: const TextStyle(color: Color(0xFF93C5FD), fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

/// Sheet "Ringkasan dan bayar": naik dari bawah 420ms easeDrawer, geser ke bawah untuk menutup.
Future<void> bukaRingkasanHp(BuildContext context) => showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: JK.card,
      sheetAnimationStyle: AnimationStyle(
        duration: Motion.sheet,
        curve: Motion.easeDrawer,
        reverseDuration: Motion.panel,
        reverseCurve: Motion.easeOut.flipped,
      ),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.92,
        child: const KasirRingkasan(dalamSheet: true),
      ),
    );

/// Keranjang, data penyewa, pembayaran, dan tombol simpan. Panel kanan di tablet, sheet di HP.
class KasirRingkasan extends ConsumerStatefulWidget {
  const KasirRingkasan({super.key, this.dalamSheet = false});
  final bool dalamSheet;

  @override
  ConsumerState<KasirRingkasan> createState() => _KasirRingkasanState();
}

class _KasirRingkasanState extends ConsumerState<KasirRingkasan> {
  Map<String, String> _err = {};
  bool _menyimpan = false;

  Future<void> _simpan() async {
    final k = ref.read(kasirProvider.notifier);
    final router = GoRouter.of(context);
    final nav = Navigator.of(context);
    final err = k.periksa();
    setState(() => _err = err);
    if (err.isNotEmpty) {
      Toast.error(context, err.values.first);
      return;
    }
    setState(() => _menyimpan = true);
    try {
      final (trx, pesan) = await ref.read(transaksiRepoProvider).buat(k.payload());
      if (!mounted) return;
      Toast.success(context, pesan);
      k.reset();
      setState(() => _err = {});
      if (widget.dalamSheet) nav.pop();
      router.push('/nota/${trx.id}');
    } catch (e) {
      final ex = ApiException.from(e);
      if (!mounted) return;
      setState(() => _err = ex.fields);
      Toast.error(context, ex.message);
      if (ex.fields.containsKey('barang_ids')) ref.invalidate(katalogProvider);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(kasirProvider);
    final k = ref.read(kasirProvider.notifier);
    final v = s.versi;

    final keranjang = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('Barang disewa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
        if (s.keranjang.isNotEmpty)
          TextButton(onPressed: k.kosongkanKeranjang, child: const Text('Kosongkan')),
      ]),
      const SizedBox(height: 6),
      if (s.keranjang.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: JK.input,
            borderRadius: BorderRadius.circular(JK.radiusControl),
            border: Border.all(color: _err.containsKey('barang_ids') ? JK.red : JK.border),
          ),
          child: Column(children: [
            const Text('Keranjang masih kosong', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Muted(_err['barang_ids'] ?? 'Ketuk barang di katalog untuk menambahkannya.'),
          ]),
        )
      else
        for (final it in s.keranjang)
          TweenAnimationBuilder<double>(
            key: ValueKey(it.id),
            tween: Tween(begin: 0, end: 1),
            duration: Motion.small,
            curve: Motion.easeOut,
            builder: (c, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: Motion.reduced(c) ? 1 : 0.96 + 0.04 * t, child: child),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                decoration: BoxDecoration(
                    color: JK.input, borderRadius: BorderRadius.circular(JK.radiusControl), border: Border.all(color: JK.border)),
                child: Row(children: [
                  ItemIcon(it.type, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(it.kode, style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        UkuranBadge(it.ukuran),
                      ]),
                      Muted(it.nama, size: 12),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Hapus ${it.kode} dari keranjang',
                    onPressed: () => k.toggle(it),
                    icon: const Icon(Icons.close_rounded, size: 18, color: JK.muted),
                  ),
                ]),
              ),
            ),
          ),
      if (_err['barang_ids'] != null && s.keranjang.isNotEmpty)
        Text(_err['barang_ids']!, style: const TextStyle(color: JK.red, fontSize: 12)),
    ]);

    final penyewa = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Data penyewa dan jaminan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      const SizedBox(height: 12),
      JkField(
        key: ValueKey('nama$v'),
        label: 'Nama penyewa',
        wajib: true,
        initial: s.nama,
        error: _err['nama_penyewa_manual'],
        textInputAction: TextInputAction.next,
        onChanged: (x) => k.set((s) => s.copyWith(nama: x)),
      ),
      const SizedBox(height: 12),
      JkField(
        key: ValueKey('hp$v'),
        label: 'No. WhatsApp',
        initial: s.noHp,
        hint: '0812 3456 7890',
        keyboard: TextInputType.phone,
        error: _err['no_hp_manual'],
        onChanged: (x) => k.set((s) => s.copyWith(noHp: x)),
      ),
      const SizedBox(height: 12),
      const FieldLabel('Jaminan', wajib: true),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final j in pilihanJaminan)
          ChoiceChipJk(label: j, selected: s.jaminan == j, onTap: () => k.set((s) => s.copyWith(jaminan: j))),
      ]),
      if (s.jaminan == 'Lainnya') ...[
        const SizedBox(height: 10),
        TextFormField(
          key: ValueKey('jl$v'),
          initialValue: s.jaminanLain,
          onChanged: (x) => k.set((s) => s.copyWith(jaminanLain: x)),
          decoration: InputDecoration(hintText: 'Contoh: deposit uang Rp200.000', errorText: _err['jenis_jaminan']),
        ),
      ] else if (_err['jenis_jaminan'] != null)
        Text(_err['jenis_jaminan']!, style: const TextStyle(color: JK.red, fontSize: 12)),
    ]);

    final bayar = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      const SizedBox(height: 12),
      JkField(
        key: ValueKey('harga$v'),
        label: 'Harga sewa',
        wajib: true,
        rupiah: true,
        initial: ribuan(s.harga),
        error: _err['harga_sewa'],
        onChanged: (x) => k.set((s) => s.copyWith(harga: angka(x))),
      ),
      const SizedBox(height: 12),
      if (!s.booking) ...[
        Segmented<bool>(
          expand: true,
          items: const [(false, 'Lunas'), (true, 'DP')],
          value: s.dp,
          onChanged: (x) => k.set((s) => s.copyWith(dp: x)),
        ),
        const SizedBox(height: 12),
      ],
      AnimatedSwitcher(
        duration: Motion.fade(context, Motion.small),
        switchInCurve: Motion.easeOut,
        switchOutCurve: Motion.easeOut,
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
        layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, ?cur]),
        child: s.skemaDp
            ? Column(key: const ValueKey('dp'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (s.booking)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: JK.purpleSoft, borderRadius: BorderRadius.circular(JK.radiusControl)),
                    child: Text(
                      'Booking wajib DP. Barang dikunci mulai ${tglPendek(s.mulai.subtract(const Duration(days: 2)))}, 2 hari sebelum tanggal ambil.',
                      style: const TextStyle(color: JK.purple, fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
                    ),
                  ),
                JkField(
                  key: ValueKey('dp$v'),
                  label: 'DP dibayar sekarang',
                  wajib: true,
                  rupiah: true,
                  initial: ribuan(s.jumlahDp),
                  error: _err['jumlah_dibayar'],
                  onChanged: (x) => k.set((s) => s.copyWith(jumlahDp: angka(x))),
                ),
              ])
            : const SizedBox(key: ValueKey('lunas'), width: double.infinity),
      ),
      const SizedBox(height: 12),
      const FieldLabel('Metode bayar', wajib: true),
      Row(children: [
        for (final (m, l) in const [('tunai', 'Tunai'), ('transfer', 'Transfer')]) ...[
          Expanded(child: ChoiceChipJk(label: l, selected: s.metode == m, onTap: () => k.set((s) => s.copyWith(metode: m)))),
          if (m == 'tunai') const SizedBox(width: 8),
        ],
      ]),
      const SizedBox(height: 12),
      JkField(
        key: ValueKey('ket$v'),
        label: 'Keterangan',
        initial: s.keterangan,
        maxLines: 2,
        onChanged: (x) => k.set((s) => s.copyWith(keterangan: x)),
      ),
    ]);

    Widget baris(String l, String nilai, {bool tebal = false, Color? warna}) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            Expanded(child: Text(l, style: TextStyle(color: tebal ? JK.text : JK.muted, fontSize: 13, fontWeight: tebal ? FontWeight.w700 : FontWeight.w500))),
            Text(nilai, style: TextStyle(fontWeight: FontWeight.w800, fontSize: tebal ? 16 : 14, color: warna ?? JK.text)),
          ]),
        );

    final total = Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(color: JK.card, border: Border(top: BorderSide(color: JK.border))),
      child: SafeArea(
        top: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          baris('Harga sewa (${s.keranjang.length} barang, ${s.lama} hari)', rupiah(s.harga)),
          baris(s.skemaDp ? 'DP dibayar sekarang' : 'Dibayar sekarang', rupiah(s.dibayar), warna: JK.green),
          if (s.skemaDp) baris(s.booking ? 'Sisa saat barang diambil' : 'Sisa saat barang kembali', rupiah(s.sisa), tebal: true, warna: JK.red),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: s.booking ? JK.purple : JK.green),
            onPressed: _menyimpan ? null : _simpan,
            child: _menyimpan
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text(s.booking ? 'Simpan booking' : 'Simpan transaksi'),
          ),
        ]),
      ),
    );

    return Column(children: [
      Padding(
        padding: EdgeInsets.fromLTRB(20, widget.dalamSheet ? 0 : 24, 20, 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.booking ? 'Ringkasan booking' : 'Ringkasan sewa',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Muted('${s.keranjang.length} barang, ${tglPendek(s.mulai)} – ${tglPendek(s.kembali)}'),
            ]),
          ),
          if (s.booking) const Pill(label: 'Booking', fg: JK.purple, bg: JK.purpleSoft),
        ]),
      ),
      const Divider(),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          keranjang,
          const SizedBox(height: 20),
          penyewa,
          const SizedBox(height: 20),
          bayar,
        ]),
      ),
      total,
    ]);
  }
}
