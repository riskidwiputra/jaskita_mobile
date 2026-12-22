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

  testWidgets('terima barang kembali butuh peringatan dan centang dulu', (tester) async {
    final repo = await _buka(tester, _trx({'status': 'berjalan', 'dibayar': 100000, 'sisa': 100000}));

    await tester.tap(find.text('Terima barang kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Terima barang kembali').last);
    await tester.pumpAndSettle();

    expect(find.text('Barang benar sudah kembali?'), findsOneWidget);
    expect(find.text('JP007'), findsWidgets, reason: 'ringkasan menampilkan barang');

    // Tombol terkunci sebelum dicentang.
    await tester.tap(find.text('Ya, terima barang'));
    await tester.pumpAndSettle();
    expect(repo.panggilan, isEmpty);

    await tester.tap(find.text('Barang sudah saya terima dan cek kondisinya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, terima barang'));
    await tester.pumpAndSettle();
    expect(repo.panggilan, ['kembalikan']);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('batal di peringatan tidak mengubah apa pun', (tester) async {
    final repo = await _buka(tester, _trx({'status': 'berjalan', 'dibayar': 200000, 'sisa': 0}));

    await tester.tap(find.text('Terima barang kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Terima barang kembali').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal').last);
    await tester.pumpAndSettle();

    expect(find.text('Barang benar sudah kembali?'), findsNothing);
    expect(repo.panggilan, isEmpty);
  });
}
