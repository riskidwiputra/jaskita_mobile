import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jaskita_mobile/core/models.dart';
import 'package:jaskita_mobile/features/transaksi/transaksi_data.dart';
import 'package:jaskita_mobile/features/transaksi/transaksi_detail_page.dart';
import 'package:material_ui/material_ui.dart';

class _RepoPalsu extends TransaksiRepo {
  _RepoPalsu(super.ref);
  final panggilan = <String>[];
  Map<String, Object?>? argumen;

  @override
  Future<String> kembalikan(int id, {int? dendaJumlah, String? dendaAlasan, String? metode}) async {
    panggilan.add('kembalikan');
    return 'Barang dari #$id diterima kembali';
  }

  @override
  Future<String> batalKembali(int id, {bool batalkanPelunasan = false, bool hapusDenda = false}) async {
    panggilan.add('batalKembali');
    argumen = {'batalkan_pelunasan': batalkanPelunasan, 'hapus_denda': hapusDenda};
    return 'Transaksi #$id kembali Berjalan';
  }
}

Transaksi _trx(Map<String, dynamic> j) => Transaksi.fromJson({
      'id': 77, 'status_tampilan': j['status'], 'terlambat_hari': 0, 'nama_penyewa': 'Budi', 'jenis_jaminan': 'KTP',
      'tanggal_sewa': '2026-12-18', 'tanggal_kembali_rencana': '2026-12-21', 'harga_sewa': 200000, 'skema_bayar': 'dp',
      'barang': [{'id': 3, 'kode_barang': 'JP007', 'nama_barang': 'Jas Hitam', 'ukuran': 'L', 'type': 'Jas Pria'}],
      ...j,
    });

class _Wadah {
  _RepoPalsu? repo;
  List<String> get panggilan => repo?.panggilan ?? const [];
  Map<String, Object?>? get argumen => repo?.argumen;
}

Future<_Wadah> _buka(WidgetTester tester, Transaksi t) async {
  tester.view.physicalSize = const Size(1400, 2200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final wadah = _Wadah();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      transaksiDetailProvider.overrideWith((ref, id) async => t),
      transaksiRepoProvider.overrideWith((ref) => wadah.repo = _RepoPalsu(ref)),
    ],
    child: const MaterialApp(home: TransaksiDetailPage(id: 77)),
  ));
  await tester.pumpAndSettle();
  return wadah;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('transaksi selesai bisa dikembalikan ke berjalan', (tester) async {
    final repo = await _buka(tester, _trx({
      'status': 'selesai', 'tanggal_kembali_aktual': '2026-12-20', 'dibayar': 200000, 'sisa': 0,
      'pembayaran': [
        {'jumlah': 100000, 'jenis': 'dp', 'metode': 'tunai', 'dibayar_pada': '2026-12-18T03:00:00Z'},
        {'jumlah': 100000, 'jenis': 'pelunasan', 'metode': 'tunai', 'dibayar_pada': '2026-12-20T03:00:00Z'},
      ],
      'denda': [{'id': 1, 'jumlah': 15000, 'alasan': 'Noda', 'tanggal': '2026-12-20'}],
    }));

    await tester.tap(find.text('Batalkan pengembalian'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Batalkan pelunasan'), findsOneWidget);
    expect(find.textContaining('Hapus denda'), findsOneWidget);

    // Pelunasan sudah benar dibayar: jangan dibatalkan.
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jadikan Berjalan'));
    await tester.pumpAndSettle();
    expect(find.text('Kembalikan ke Berjalan?'), findsOneWidget);
    await tester.tap(find.text('Barang memang belum dikembalikan penyewa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, jadikan Berjalan'));
    await tester.pumpAndSettle();

    expect(repo.panggilan, ['batalKembali']);
    expect(repo.argumen, {'batalkan_pelunasan': false, 'hapus_denda': true});

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
