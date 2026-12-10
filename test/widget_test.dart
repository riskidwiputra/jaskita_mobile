import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jaskita_mobile/core/format.dart';
import 'package:jaskita_mobile/core/inputs.dart';
import 'package:jaskita_mobile/core/models.dart';
import 'package:jaskita_mobile/core/motion.dart';
import 'package:jaskita_mobile/core/widgets.dart';
import 'package:jaskita_mobile/features/kasir/kasir_data.dart';
import 'package:material_ui/material_ui.dart';

KatalogItem item(int id, String kode) =>
    KatalogItem.fromJson({'id': id, 'kode_barang': kode, 'nama_barang': 'Jas $kode', 'type': 'Jas Pria', 'ukuran': 'L', 'terkunci': false});

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('format rupiah dan tanggal mengikuti web', () {
    expect(rupiah(150000), 'Rp150.000');
    expect(angka('Rp 1.250.000'), 1250000);
    expect(isoTanggal(DateTime(2026, 12, 9)), '2026-12-09');
    expect(tglPendek(DateTime(2026, 12, 20)), '20 Des');
    expect(lamaHari(DateTime(2026, 12, 10), DateTime(2026, 12, 13)), 4);
  });

  test('token motion tidak memakai ease-in dan durasi UI di bawah 300ms', () {
    for (final c in [Motion.easeOut, Motion.easeInOut, Motion.easeDrawer]) {
      expect(c.transform(0.25), greaterThanOrEqualTo(0.0));
    }
    expect(Motion.easeOut.transform(0.2), greaterThan(0.5), reason: 'ease-out cepat di awal');
    for (final d in [Motion.press, Motion.small, Motion.panel, Motion.chart]) {
      expect(d.inMilliseconds, lessThan(300));
    }
  });

  group('kasir', () {
    late ProviderContainer c;
    setUp(() => c = ProviderContainer());
    tearDown(() => c.dispose());

    test('sewa lunas: dibayar = harga, tanpa sisa', () {
      final k = c.read(kasirProvider.notifier);
      k.toggle(item(1, 'JP012'));
      k.set((s) => s.copyWith(nama: 'Hendra', harga: 225000));
      final s = c.read(kasirProvider);
      expect(k.periksa(), isEmpty);
      expect(s.dibayar, 225000);
      expect(s.sisa, 0);
      final p = k.payload();
      expect(p['jenis'], 'sewa');
      expect(p['skema_bayar'], 'lunas');
      expect(p['jumlah_dibayar'], isNull);
      expect(p['barang_ids'], [1]);
    });

    test('booking wajib DP dan mulai paling cepat besok', () {
      final k = c.read(kasirProvider.notifier);
      k.toggle(item(1, 'JP012'));
      k.setBooking(true);
      expect(c.read(kasirProvider).keranjang, isEmpty, reason: 'ganti mode mengosongkan keranjang');
      expect(c.read(kasirProvider).mulai.isAfter(hariIni()), isTrue);
      k.toggle(item(2, 'JW008'));
      k.set((s) => s.copyWith(nama: 'Rina', harga: 220000));
      expect(k.periksa().keys, contains('jumlah_dibayar'));
      k.set((s) => s.copyWith(jumlahDp: 110000));
      expect(k.periksa(), isEmpty);
      expect(c.read(kasirProvider).sisa, 110000);
      expect(k.payload()['jenis'], 'booking');
      expect(k.payload()['skema_bayar'], isNull);
    });

    test('jaminan lainnya memakai teks bebas', () {
      final k = c.read(kasirProvider.notifier);
      k.set((s) => s.copyWith(jaminan: 'Lainnya'));
      expect(k.periksa().keys, containsAll(['jenis_jaminan', 'barang_ids', 'nama_penyewa_manual', 'harga_sewa']));
      k.set((s) => s.copyWith(jaminanLain: 'Deposit Rp200.000'));
      expect(k.payload()['jenis_jaminan'], 'Deposit Rp200.000');
    });

    test('reset mengosongkan form dan membuat ulang isian', () {
      final k = c.read(kasirProvider.notifier);
      k.toggle(item(1, 'JP012'));
      k.set((s) => s.copyWith(nama: 'Hendra'));
      final v = c.read(kasirProvider).versi;
      k.reset();
      expect(c.read(kasirProvider).keranjang, isEmpty);
      expect(c.read(kasirProvider).nama, '');
      expect(c.read(kasirProvider).versi, v + 1);
    });
  });

  test('model transaksi membaca respons API', () {
    final t = Transaksi.fromJson({
      'id': 131, 'status': 'booking', 'status_tampilan': 'booking', 'terlambat_hari': 0,
      'nama_penyewa': 'Rina', 'jenis_jaminan': 'KTP', 'tanggal_sewa': '2026-12-20',
      'tanggal_kembali_rencana': '2026-12-22', 'tanggal_kunci': '2026-12-18', 'harga_sewa': 220000,
      'skema_bayar': 'dp', 'dibayar': 110000, 'sisa': 110000,
      'barang': [{'id': 5, 'kode_barang': 'JW008', 'nama_barang': 'Jas Wanita Maroon', 'ukuran': 'S'}],
    });
    expect(t.booking, isTrue);
    expect(t.tanggalKunci, DateTime(2026, 12, 18));
    expect(t.kodeBarang, 'JW008');
  });

  testWidgets('format ribuan saat mengetik dan badge status', (tester) async {
    final ctrl = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          JkField(label: 'Harga sewa', rupiah: true, controller: ctrl),
          const StatusBadge('terlambat', terlambatHari: 2),
          const StatusBadge('booking'),
        ]),
      ),
    ));
    await tester.enterText(find.byType(TextFormField), '225000');
    expect(ctrl.text, '225.000');
    expect(find.text('Terlambat 2 hari'), findsOneWidget);
    expect(find.text('Booking'), findsOneWidget);
  });
}
