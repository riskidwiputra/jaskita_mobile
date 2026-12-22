import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jaskita_mobile/core/models.dart';
import 'package:jaskita_mobile/features/transaksi/transaksi_data.dart';
import 'package:jaskita_mobile/features/transaksi/transaksi_detail_page.dart';
import 'package:jaskita_mobile/features/transaksi/transaksi_ganti_barang.dart';
import 'package:material_ui/material_ui.dart';

class _RepoPalsu extends TransaksiRepo {
  _RepoPalsu(super.ref);
  Map<String, dynamic>? terkirim;

  @override
  Future<(Transaksi, String)> ubah(int id, Map<String, dynamic> data) async {
    terkirim = data;
    return (_transaksi, 'Transaksi #131 diubah jadi Sewa');
  }
}

final _transaksi = Transaksi.fromJson({
  'id': 131, 'status': 'booking', 'status_tampilan': 'booking', 'terlambat_hari': 0,
  'nama_penyewa': 'Rina', 'jenis_jaminan': 'KTP', 'tanggal_sewa': '2099-12-20',
  'tanggal_kembali_rencana': '2099-12-22', 'harga_sewa': 220000, 'skema_bayar': 'dp', 'dibayar': 110000, 'sisa': 110000,
  'barang': [{'id': 5, 'kode_barang': 'JP012', 'nama_barang': 'Jas Salah', 'ukuran': 'L', 'type': 'Jas Pria'}],
});

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('barang salah bisa diganti dan booking dikoreksi jadi sewa', (tester) async {
    tester.view.physicalSize = const Size(1400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    late _RepoPalsu repo;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        transaksiDetailProvider.overrideWith((ref, id) async => _transaksi),
        transaksiRepoProvider.overrideWith((ref) => repo = _RepoPalsu(ref)),
        katalogGantiProvider.overrideWith((ref, f) async => [
              KatalogItem.fromJson({'id': 5, 'kode_barang': 'JP012', 'nama_barang': 'Jas Salah', 'type': 'Jas Pria', 'terkunci': false}),
              KatalogItem.fromJson({'id': 9, 'kode_barang': 'CP004', 'nama_barang': 'Celana Benar', 'type': 'Celana Pria', 'ukuran': 'M', 'terkunci': false}),
              KatalogItem.fromJson({'id': 11, 'kode_barang': 'JP020', 'nama_barang': 'Jas Lain', 'type': 'Jas Pria', 'terkunci': true, 'alasan': 'Disewa s.d. 22 Des (#90)'}),
            ]),
      ],
      child: const MaterialApp(home: TransaksiDetailPage(id: 131)),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ubah data transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Barang (1)'), findsWidgets);

    // Hapus barang yang salah, lalu pilih penggantinya.
    await tester.tap(find.byTooltip('Hapus JP012 dari transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah barang pengganti'));
    await tester.pumpAndSettle();
    expect(find.text('Disewa s.d. 22 Des (#90)'), findsOneWidget, reason: 'barang terkunci tampil dengan alasannya');
    await tester.tap(find.text('CP004'));
    await tester.pumpAndSettle();

    // Koreksi jenis: booking jadi sewa.
    await tester.tap(find.text('Sewa (dibawa)'));
    await tester.pumpAndSettle();
    expect(find.text('Barang ditandai disewa mulai hari ini.'), findsOneWidget);

    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan perubahan #131?'), findsOneWidget, reason: 'ada peringatan sebelum disimpan');
    expect(find.text('Booking jadi Sewa'), findsOneWidget);
    await tester.tap(find.text('Ya, simpan'));
    await tester.pumpAndSettle();

    expect(repo.terkirim?['jenis'], 'sewa');
    expect(repo.terkirim?['barang_ids'], [9]);

    // Tunggu toast hilang supaya tidak ada timer tersisa.
    await tester.pump(const Duration(seconds: 10));
  });
}
