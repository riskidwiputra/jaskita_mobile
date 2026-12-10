import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../kasir/kasir_data.dart';
import 'barang_data.dart';

class BarangPage extends ConsumerStatefulWidget {
  const BarangPage({super.key});
  @override
  ConsumerState<BarangPage> createState() => _BarangPageState();
}

class _BarangPageState extends ConsumerState<BarangPage> {
  String? _type, _status;
  String _q = '', _sort = 'kode';

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    final f = (type: _type, status: _status, q: _q.trim(), sort: _sort);
    final async = ref.watch(barangListProvider(f));
    final pad = EdgeInsets.symmetric(horizontal: hp ? 16 : 28);
    final ringkas = (async.value?.extra['meta_ringkas'] as Map?)?.cast<String, dynamic>();

    final tambah = FilledButton.icon(
      onPressed: () => context.push('/barang-form'),
      icon: const Icon(Icons.add_rounded),
      label: const Text('Tambah barang'),
    );

    return SafeArea(
      left: false,
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          title: 'Barang',
          subtitle: ringkas == null ? null : '${ringkas['total']} barang, ${ringkas['tersedia']} tersedia, ${ringkas['disewa']} disewa',
          trailing: hp ? IconButton.filled(tooltip: 'Tambah barang', onPressed: () => context.push('/barang-form'), icon: const Icon(Icons.add_rounded)) : tambah,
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
                    hintText: 'Cari nama, kode, type, atau pembeli',
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: JK.muted),
                    fillColor: JK.card,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            PopupMenuButton<String>(
              tooltip: 'Urutkan',
              initialValue: _sort,
              onSelected: (v) => setState(() => _sort = v),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'kode', child: Text('Urut kode')),
                PopupMenuItem(value: 'nama', child: Text('Urut nama')),
                PopupMenuItem(value: 'harga', child: Text('Harga tertinggi')),
                PopupMenuItem(value: 'terbaru', child: Text('Terbaru')),
              ],
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: JK.card, borderRadius: BorderRadius.circular(JK.radiusControl), border: Border.all(color: JK.inputBorder)),
                child: const Row(children: [Icon(Icons.sort_rounded, size: 20, color: JK.muted), SizedBox(width: 6), Text('Urutkan', style: TextStyle(fontWeight: FontWeight.w600))]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, padding: pad, children: [
            for (final (v, l) in const [(null, 'Semua status'), ('tersedia', 'Tersedia'), ('disewa', 'Disewa')])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChipJk(label: l, selected: _status == v, onTap: () => setState(() => _status = v)),
              ),
            const SizedBox(width: 8),
            for (final t in [null, ...tipeBarang])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChipJk(label: t ?? 'Semua type', dark: true, selected: _type == t, onTap: () => setState(() => _type = t)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: async.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorState(message: '$e', onRetry: () => ref.invalidate(barangListProvider(f))),
            data: (h) => h.items.isEmpty
                ? EmptyState(
                    icon: Icons.checkroom_rounded,
                    title: _q.isEmpty && _type == null && _status == null ? 'Belum ada barang' : 'Tidak ada barang yang cocok',
                    body: _q.isEmpty && _type == null && _status == null
                        ? 'Tambahkan jas, celana, rok, atau dasi agar bisa disewakan di kasir.'
                        : 'Ubah kata pencarian atau filter.',
                    action: _q.isEmpty && _type == null && _status == null ? tambah : null,
                  )
                : RefreshIndicator(
                    onRefresh: () => ref.refresh(barangListProvider(f).future),
                    child: GridView.builder(
                      padding: pad.copyWith(bottom: 28),
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: hp ? 220 : 260,
                        mainAxisExtent: hp ? 250 : 280,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: h.items.length,
                      itemBuilder: (_, i) => _KartuBarang(b: h.items[i]),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

class _KartuBarang extends StatelessWidget {
  const _KartuBarang({required this.b});
  final Barang b;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: '${b.kode} ${b.nama}',
        onTap: () => context.push('/barang-form', extra: b),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: JK.card, borderRadius: BorderRadius.circular(JK.radiusCard), border: Border.all(color: JK.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                Container(
                  color: ItemIcon.of(b.type).$2.withValues(alpha: 0.08),
                  child: b.fotoUrl == null
                      ? Center(child: ItemIcon(b.type, size: 64))
                      : CachedNetworkImage(
                          imageUrl: b.fotoUrl!,
                          fit: BoxFit.cover,
                          fadeInDuration: const Duration(milliseconds: 150),
                          errorWidget: (_, _, _) => Center(child: ItemIcon(b.type, size: 64)),
                        ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: b.disewa
                      ? const Pill(label: 'Disewa', fg: JK.amberText, bg: JK.amberSoft, dot: true)
                      : const Pill(label: 'Tersedia', fg: JK.green, bg: JK.greenSoft, dot: true),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(b.kode, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  UkuranBadge(b.ukuran),
                ]),
                const SizedBox(height: 2),
                Text(b.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: JK.muted, fontSize: 13)),
                const SizedBox(height: 4),
                Text(rupiah(b.harga), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ]),
            ),
          ]),
        ),
      );
}
