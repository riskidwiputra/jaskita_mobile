import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/adaptive.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/inputs.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/toast.dart';
import '../../core/widgets.dart';
import '../kasir/kasir_data.dart';
import 'barang_data.dart';

/// Form tambah/ubah barang, halaman penuh. Validasi sama dengan web.
class BarangFormPage extends ConsumerStatefulWidget {
  const BarangFormPage({super.key, this.barang});
  final Barang? barang;
  @override
  ConsumerState<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends ConsumerState<BarangFormPage> {
  late final Barang? b = widget.barang;
  late final _v = <String, dynamic>{
    'nama_barang': b?.nama ?? '',
    'type': b?.type ?? 'Jas Pria',
    'ukuran': b?.ukuran ?? '',
    'jumlah_barang': 1,
    'harga_satuan': b?.harga ?? 0,
    'dibeli_oleh': b?.dibeliOleh ?? '',
    'tanggal_beli': b?.tanggalBeli,
    'merk': b?.merk ?? '',
    'toko': b?.toko ?? '',
    'keterangan': b?.keterangan ?? '',
    'link_pembelian': b?.linkPembelian ?? '',
    'lebar_dada': b?.lebarDada?.toString() ?? '',
    'panjang_badan': b?.panjangBadan?.toString() ?? '',
  };
  XFile? _foto, _video;
  Map<String, String> _err = {};
  bool _loading = false;

  bool get _baru => b == null;

  Map<String, String> _periksa() {
    String? antara(String k, num min, num max, String nama) {
      final s = '${_v[k]}'.trim();
      if (s.isEmpty) return null;
      final n = num.tryParse(s.replaceAll(',', '.'));
      return n == null || n < min || n > max ? '$nama antara $min dan $max cm.' : null;
    }

    return {
      if ('${_v['nama_barang']}'.trim().isEmpty) 'nama_barang': 'Nama barang belum diisi.',
      if ((_v['harga_satuan'] as int) <= 0) 'harga_satuan': 'Harga belum diisi.',
      if (_baru && ((_v['jumlah_barang'] as int) < 1 || (_v['jumlah_barang'] as int) > 50)) 'jumlah_barang': 'Jumlah antara 1 dan 50.',
      'lebar_dada': ?antara('lebar_dada', 60, 160, 'Lebar dada'),
      'panjang_badan': ?antara('panjang_badan', 40, 120, 'Panjang badan'),
    };
  }

  Future<void> _pilihFoto(ImageSource src) async {
    final f = await ImagePicker().pickImage(source: src, maxWidth: 1600, imageQuality: 85);
    if (f == null) return;
    if (await f.length() > 5 * 1024 * 1024) {
      if (mounted) Toast.error(context, 'Ukuran foto maksimal 5 MB. Pilih foto lain.');
      return;
    }
    setState(() => _foto = f);
  }

  Future<void> _pilihVideo() async {
    final f = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
    if (f == null) return;
    if (await f.length() > 12 * 1024 * 1024) {
      if (mounted) Toast.error(context, 'Ukuran video maksimal 12 MB. Pilih video yang lebih pendek.');
      return;
    }
    setState(() => _video = f);
  }

  Future<void> _simpan() async {
    final err = _periksa();
    setState(() => _err = err);
    if (err.isNotEmpty) {
      Toast.error(context, err.values.first);
      return;
    }
    setState(() => _loading = true);
    final data = Map<String, dynamic>.of(_v)..updateAll((k, v) => v is String && v.trim().isEmpty ? null : v);
    if (!_baru) data.remove('jumlah_barang');
    try {
      final msg = await ref.read(barangRepoProvider).simpan(id: b?.id, data: data, foto: _foto, video: _video);
      if (!mounted) return;
      Toast.success(context, msg);
      context.pop();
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

  Future<void> _hapus() async {
    if (!await konfirmasi(context,
        judul: 'Hapus barang ${b!.kode}?',
        isi: 'Barang tidak muncul lagi di kasir. Riwayat transaksinya tetap tersimpan.',
        aksi: 'Hapus barang')) {
      return;
    }
    try {
      final msg = await ref.read(barangRepoProvider).hapus(b!.id);
      if (!mounted) return;
      Toast.success(context, msg);
      context.pop();
    } catch (e) {
      if (mounted) Toast.error(context, ApiException.from(e).message);
    }
  }

  Widget _field(String k, String label, {bool wajib = false, bool rupiah = false, TextInputType? keyboard, String? hint, String? suffix, int maxLines = 1}) =>
      JkField(
        label: label,
        wajib: wajib,
        rupiah: rupiah,
        keyboard: keyboard,
        hint: hint,
        suffix: suffix,
        maxLines: maxLines,
        initial: rupiah ? ribuan(_v[k] as int) : '${_v[k] ?? ''}',
        error: _err[k],
        onChanged: (x) => _v[k] = rupiah ? angka(x) : (k == 'jumlah_barang' ? (int.tryParse(x.trim()) ?? 0) : x),
      );

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    Widget dua(Widget a, Widget c) => hp
        ? Column(children: [a, const SizedBox(height: 14), c])
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 14), Expanded(child: c)]);

    final media = JkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Foto dan video', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 3 / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(JK.radiusControl),
            child: Container(
              color: JK.input,
              child: _foto != null
                  ? Image.file(File(_foto!.path), fit: BoxFit.cover)
                  : b?.fotoUrl != null
                      ? CachedNetworkImage(imageUrl: b!.fotoUrl!, fit: BoxFit.cover)
                      : Center(child: ItemIcon(_v['type'] as String, size: 72)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _pilihFoto(ImageSource.camera), icon: const Icon(Icons.photo_camera_rounded, size: 18), label: const Text('Kamera'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: () => _pilihFoto(ImageSource.gallery), icon: const Icon(Icons.photo_library_rounded, size: 18), label: const Text('Galeri'))),
        ]),
        if (_err['foto'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_err['foto']!, style: const TextStyle(color: JK.red, fontSize: 12))),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pilihVideo,
          icon: const Icon(Icons.videocam_rounded, size: 18),
          label: Text(_video != null ? 'Video dipilih: ${_video!.name}' : (b?.videoUrl != null ? 'Ganti video' : 'Tambah video (maks 12 MB)'), overflow: TextOverflow.ellipsis),
        ),
        if (_err['video'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_err['video']!, style: const TextStyle(color: JK.red, fontSize: 12))),
      ]),
    );

    final data = JkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Data barang', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        _field('nama_barang', 'Nama barang', wajib: true, hint: 'Jas Pria Slim Navy'),
        const SizedBox(height: 14),
        const FieldLabel('Type', wajib: true),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in tipeBarang)
            ChoiceChipJk(label: t, selected: _v['type'] == t, onTap: _baru ? () => setState(() => _v['type'] = t) : () => Toast.error(context, 'Type tidak bisa diubah karena menentukan kode barang.')),
        ]),
        const SizedBox(height: 14),
        dua(_field('ukuran', 'Ukuran', hint: 'S, M, L, XL, atau 38'), _field('harga_satuan', 'Harga satuan', wajib: true, rupiah: true)),
        const SizedBox(height: 14),
        if (_baru) ...[
          _field('jumlah_barang', 'Jumlah unit', wajib: true, keyboard: TextInputType.number),
          const SizedBox(height: 4),
          const Muted('Setiap unit mendapat kode sendiri, misalnya JP014 dan JP015.', size: 12),
          const SizedBox(height: 14),
        ],
        dua(_field('lebar_dada', 'Lebar dada', keyboard: TextInputType.number, suffix: 'cm'), _field('panjang_badan', 'Panjang badan', keyboard: TextInputType.number, suffix: 'cm')),
      ]),
    );

    final beli = JkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Pembelian', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        dua(_field('dibeli_oleh', 'Dibeli oleh'), _field('merk', 'Merk')),
        const SizedBox(height: 14),
        dua(
          _field('toko', 'Toko'),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const FieldLabel('Tanggal beli'),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2015),
                  lastDate: hariIni(),
                  initialDate: parseTanggal(_v['tanggal_beli'] as String?) ?? hariIni(),
                );
                if (d != null) setState(() => _v['tanggal_beli'] = isoTanggal(d));
              },
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text(_v['tanggal_beli'] == null ? 'Pilih tanggal' : tglSedang(parseTanggal(_v['tanggal_beli'] as String?))),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        _field('link_pembelian', 'Link pembelian', keyboard: TextInputType.url),
        const SizedBox(height: 14),
        _field('keterangan', 'Keterangan', maxLines: 3),
      ]),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: JK.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(_baru ? 'Tambah barang' : 'Ubah barang ${b!.kode}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [
          if (!_baru) IconButton(tooltip: 'Hapus barang', onPressed: _hapus, icon: const Icon(Icons.delete_outline_rounded, color: JK.red)),
        ],
      ),
      body: ListView(padding: EdgeInsets.all(hp ? 16 : 24), children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: hp
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [data, const SizedBox(height: 14), media, const SizedBox(height: 14), beli])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 300, child: media),
                    const SizedBox(width: 16),
                    Expanded(child: Column(children: [data, const SizedBox(height: 16), beli])),
                  ]),
          ),
        ),
      ]),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(color: JK.card, border: Border(top: BorderSide(color: JK.border))),
        child: SafeArea(
          top: false,
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (!hp) ...[OutlinedButton(onPressed: () => context.pop(), child: const Text('Batal')), const SizedBox(width: 10)],
            Expanded(
              flex: hp ? 1 : 0,
              child: FilledButton(
                onPressed: _loading ? null : _simpan,
                child: Text(_loading ? 'Menyimpan…' : (_baru ? 'Simpan barang' : 'Simpan perubahan')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
