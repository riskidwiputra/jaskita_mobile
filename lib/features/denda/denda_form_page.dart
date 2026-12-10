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
import 'denda_data.dart';

class DendaFormArgs {
  const DendaFormArgs({this.denda, this.transaksiId});
  final DendaItem? denda;
  final int? transaksiId;
}

const saranAlasan = ['Terlambat mengembalikan', 'Rusak', 'Hilang', 'Noda'];

/// Form denda halaman penuh (HP, dan dari detail transaksi).
class DendaFormPage extends StatelessWidget {
  const DendaFormPage({super.key, this.denda, this.transaksiId});
  final DendaItem? denda;
  final int? transaksiId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: JK.bg,
          surfaceTintColor: Colors.transparent,
          title: Text(denda == null ? 'Tambah denda' : 'Ubah denda', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DendaForm(denda: denda, transaksiId: transaksiId, onSelesai: () => context.pop()),
          ),
        ),
      );
}

/// Isi form denda, dipakai di panel kanan (tablet) dan halaman penuh.
class DendaForm extends ConsumerStatefulWidget {
  const DendaForm({super.key, this.denda, this.transaksiId, required this.onSelesai});
  final DendaItem? denda;
  final int? transaksiId;
  final VoidCallback onSelesai;
  @override
  ConsumerState<DendaForm> createState() => _DendaFormState();
}

class _DendaFormState extends ConsumerState<DendaForm> {
  late int? _trx = widget.denda?.transaksiId ?? widget.transaksiId;
  late String? _trxLabel = widget.denda == null ? null : '#${widget.denda!.transaksiId} ${widget.denda!.namaPenyewa ?? ''}';
  late int _jumlah = widget.denda?.jumlah ?? 0;
  late final _alasan = TextEditingController(text: widget.denda?.alasan ?? '');
  Map<String, String> _err = {};
  bool _loading = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _pilihTransaksi() async {
    final r = await showModalBottomSheet<OpsiTransaksi>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: JK.card,
      builder: (_) => const _PickerTransaksi(),
    );
    if (r != null) {
      setState(() {
        _trx = r.id;
        _trxLabel = r.label;
      });
    }
  }

  Future<void> _simpan() async {
    final err = {
      if (_trx == null) 'transaksi_sewa_id': 'Pilih transaksi yang dikenai denda.',
      if (_jumlah <= 0) 'jumlah': 'Jumlah denda belum diisi.',
    };
    setState(() => _err = err);
    if (err.isNotEmpty) return;
    setState(() => _loading = true);
    try {
      final msg = await ref.read(dendaRepoProvider).simpan(
          id: widget.denda?.id, transaksiId: _trx!, jumlah: _jumlah, alasan: _alasan.text.trim().isEmpty ? null : _alasan.text.trim());
      if (!mounted) return;
      Toast.success(context, msg);
      widget.onSelesai();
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
    final d = widget.denda!;
    if (!await konfirmasi(context, judul: 'Hapus denda ${rupiah(d.jumlah)}?', isi: 'Denda untuk transaksi #${d.transaksiId} dihapus dari catatan.', aksi: 'Hapus denda')) return;
    try {
      final msg = await ref.read(dendaRepoProvider).hapus(d);
      if (!mounted) return;
      Toast.success(context, msg);
      widget.onSelesai();
    } catch (e) {
      if (mounted) Toast.error(context, ApiException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        const FieldLabel('Transaksi', wajib: true),
        Pressable(
          onTap: widget.transaksiId != null && widget.denda == null ? null : _pilihTransaksi,
          semanticLabel: 'Pilih transaksi',
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: JK.input,
              borderRadius: BorderRadius.circular(JK.radiusControl),
              border: Border.all(color: _err['transaksi_sewa_id'] != null ? JK.red : JK.inputBorder),
            ),
            child: Row(children: [
              Expanded(
                child: Text(_trxLabel ?? (_trx != null ? 'Transaksi #$_trx' : 'Pilih transaksi'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: _trx == null ? const Color(0xFF94A3B8) : JK.text)),
              ),
              if (!(widget.transaksiId != null && widget.denda == null)) const Icon(Icons.expand_more_rounded, color: JK.muted),
            ]),
          ),
        ),
        if (_err['transaksi_sewa_id'] != null)
          Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(_err['transaksi_sewa_id']!, style: const TextStyle(color: JK.red, fontSize: 12))),
        const SizedBox(height: 14),
        JkField(label: 'Jumlah denda', wajib: true, rupiah: true, initial: ribuan(_jumlah), error: _err['jumlah'], onChanged: (v) => _jumlah = angka(v)),
        const SizedBox(height: 14),
        JkField(label: 'Alasan', controller: _alasan, hint: 'Terlambat 2 hari'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in saranAlasan)
            ChoiceChipJk(label: a, selected: _alasan.text == a, onTap: () => setState(() => _alasan.text = a)),
        ]),
        const SizedBox(height: 24),
        FilledButton(onPressed: _loading ? null : _simpan, child: Text(widget.denda == null ? 'Simpan denda' : 'Simpan perubahan')),
        if (widget.denda != null) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: JK.red),
            onPressed: _hapus,
            child: const Text('Hapus denda'),
          ),
        ],
      ]);
}

class _PickerTransaksi extends ConsumerStatefulWidget {
  const _PickerTransaksi();
  @override
  ConsumerState<_PickerTransaksi> createState() => _PickerTransaksiState();
}

class _PickerTransaksiState extends ConsumerState<_PickerTransaksi> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(opsiTransaksiProvider(_q.trim()));
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(hintText: 'Cari nama penyewa atau #nomor', prefixIcon: Icon(Icons.search_rounded, size: 20)),
          ),
        ),
        Expanded(
          child: async.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Muted('$e')),
            data: (list) => list.isEmpty
                ? const Center(child: Muted('Tidak ada transaksi yang cocok.'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) => ListTile(
                      title: Text(list[i].label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: StatusBadge(list[i].status),
                      onTap: () => Navigator.pop(context, list[i]),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}
